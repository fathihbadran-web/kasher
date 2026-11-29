import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

typedef M = Map<String, dynamic>;

double v(dynamic x) => x == null ? 0.0 : (x as num).toDouble();
String fmt(num x) => x.toStringAsFixed(2);
String n(num x) => x == x.roundToDouble() ? x.toInt().toString() : x.toString();
double d(String s) {
  const a = '٠١٢٣٤٥٦٧٨٩';
  var t = s.trim().replaceAll('٫', '.').replaceAll(',', '.');
  for (var i = 0; i < 10; i++) {
    t = t.replaceAll(a[i], '$i');
  }
  return double.tryParse(t) ?? 0;
}

class DB {
  static Database? _d;
  static Future<Database> get db async => _d ??= await openDatabase(
        join(await getDatabasesPath(), 'pos.db'),
        version: 1,
        onCreate: (x, _) async {
          await x.execute('CREATE TABLE products(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT, barcode TEXT, price REAL, cost REAL, qty REAL)');
          await x.execute('CREATE TABLE sales(id INTEGER PRIMARY KEY AUTOINCREMENT, date TEXT, total REAL, discount REAL, profit REAL)');
          await x.execute('CREATE TABLE sale_items(id INTEGER PRIMARY KEY AUTOINCREMENT, sale_id INTEGER, name TEXT, price REAL, cost REAL, qty REAL)');
        },
      );

  static Future<List<M>> products([String q = '']) async => (await db).query('products',
      where: q.isEmpty ? null : 'name LIKE ? OR barcode = ?',
      whereArgs: q.isEmpty ? null : ['%$q%', q],
      orderBy: 'name');

  static Future<M?> byBarcode(String b) async {
    final r = await (await db).query('products', where: 'barcode = ?', whereArgs: [b], limit: 1);
    return r.isEmpty ? null : r.first;
  }

  static Future<void> saveProduct(M p) async {
    final x = await db;
    if (p['id'] == null) {
      await x.insert('products', p);
    } else {
      await x.update('products', p, where: 'id = ?', whereArgs: [p['id']]);
    }
  }

  static Future<void> delProduct(int id) async => (await db).delete('products', where: 'id = ?', whereArgs: [id]);

  static Future<int> saveSale(List<M> lines, double discount) async {
    double sub = 0, profit = 0;
    for (final l in lines) {
      sub += v(l['price']) * v(l['qty']);
      profit += (v(l['price']) - v(l['cost'])) * v(l['qty']);
    }
    final total = sub - discount < 0 ? 0.0 : sub - discount;
    return (await db).transaction((t) async {
      final id = await t.insert('sales', {'date': DateTime.now().toIso8601String(), 'total': total, 'discount': discount, 'profit': profit - discount});
      for (final l in lines) {
        await t.insert('sale_items', {'sale_id': id, 'name': l['name'], 'price': l['price'], 'cost': l['cost'], 'qty': l['qty']});
        await t.rawUpdate('UPDATE products SET qty = qty - ? WHERE id = ?', [l['qty'], l['id']]);
      }
      return id;
    });
  }

  static Future<M> report(DateTime a, DateTime b) async {
    final r = await (await db).rawQuery(
        'SELECT COUNT(*) c, COALESCE(SUM(total),0) t, COALESCE(SUM(discount),0) d, COALESCE(SUM(profit),0) p FROM sales WHERE date >= ? AND date < ?',
        [a.toIso8601String(), b.add(const Duration(days: 1)).toIso8601String()]);
    return r.first;
  }
}
