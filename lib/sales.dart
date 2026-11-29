import 'package:flutter/material.dart';
import 'db.dart';
import 'printer.dart';
import 'products.dart';

class SalesPage extends StatefulWidget {
  const SalesPage({super.key});
  @override
  State<SalesPage> createState() => _SalesState();
}

class _SalesState extends State<SalesPage> {
  final cart = <M>[];
  var results = <M>[];
  final search = TextEditingController();
  final disc = TextEditingController();
  bool busy = false;

  double get sub => cart.fold(0.0, (s, e) => s + v(e['price']) * v(e['qty']));
  double get total {
    final t = sub - d(disc.text);
    return t < 0 ? 0 : t;
  }

  void snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  void add(M p) {
    final i = cart.indexWhere((e) => e['id'] == p['id']);
    setState(() {
      if (i >= 0) {
        cart[i]['qty'] = v(cart[i]['qty']) + 1;
      } else {
        cart.add({'id': p['id'], 'name': p['name'], 'price': v(p['price']), 'cost': v(p['cost']), 'qty': 1.0});
      }
      results = [];
      search.clear();
    });
  }

  Future<void> scan() async {
    final code = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const ScanPage()));
    if (code == null) return;
    final p = await DB.byBarcode(code);
    if (p == null) {
      if (mounted) snack('الباركود غير مسجل');
    } else {
      add(p);
    }
  }

  Future<void> checkout() async {
    setState(() => busy = true);
    final lines = List<M>.from(cart);
    final dsc = d(disc.text);
    final t = total;
    final id = await DB.saveSale(lines, dsc);
    final ok = await Printer.printSale(id, lines, dsc, t);
    if (!mounted) return;
    setState(() {
      cart.clear();
      disc.clear();
      busy = false;
    });
    snack(ok ? 'تم البيع والطباعة' : 'تم حفظ البيع، لكن لم تتم الطباعة (راجع إعدادات الطابعة)');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('المبيعات')),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: search,
                  decoration: const InputDecoration(hintText: 'ابحث بالاسم أو الباركود', prefixIcon: Icon(Icons.search), border: OutlineInputBorder()),
                  onChanged: (q) async {
                    final r = q.isEmpty ? <M>[] : await DB.products(q);
                    if (mounted) setState(() => results = r);
                  },
                  onSubmitted: (q) {
                    if (results.length == 1) add(results.first);
                  },
                ),
              ),
              IconButton(onPressed: scan, icon: const Icon(Icons.qr_code_scanner, size: 32)),
            ]),
          ),
          if (results.isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 180),
              child: ListView(shrinkWrap: true, children: [
                for (final p in results) ListTile(title: Text('${p['name']}'), trailing: Text(fmt(v(p['price']))), onTap: () => add(p)),
              ]),
            ),
          Expanded(
            child: ListView(children: [
              for (final e in cart)
                ListTile(
                  title: Text('${e['name']}'),
                  subtitle: Text('${fmt(v(e['price']))} × ${n(v(e['qty']))} = ${fmt(v(e['price']) * v(e['qty']))}'),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () => setState(() {
                              final q = v(e['qty']);
                              if (q > 1) {
                                e['qty'] = q - 1;
                              } else {
                                cart.remove(e);
                              }
                            })),
                    IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: () => setState(() => e['qty'] = v(e['qty']) + 1)),
                    IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => setState(() => cart.remove(e))),
                  ]),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              TextField(
                controller: disc,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(labelText: 'خصم (اختياري)', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 8),
              Text('الإجمالي: ${fmt(total)}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: cart.isEmpty || busy ? null : checkout,
                  icon: const Icon(Icons.print),
                  label: const Text('إتمام البيع وطباعة'),
                ),
              ),
            ]),
          ),
        ]),
      );
}
