import 'package:flutter/material.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'db.dart';
import 'printer.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});
  @override
  State<ReportsPage> createState() => _ReportsState();
}

class _ReportsState extends State<ReportsPage> {
  static DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);
  DateTime a = _day(DateTime.now()), b = _day(DateTime.now());
  M r = {};
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final x = await DB.report(a, b);
    if (mounted) setState(() => r = x);
  }

  Future<void> pick(bool from) async {
    final t = await showDatePicker(context: context, initialDate: from ? a : b, firstDate: DateTime(2020), lastDate: DateTime(2100));
    if (t == null) return;
    setState(() {
      if (from) {
        a = _day(t);
        if (a.isAfter(b)) b = a;
      } else {
        b = _day(t);
        if (b.isBefore(a)) a = b;
      }
    });
    load();
  }

  String s(DateTime t) => '${t.year}/${t.month}/${t.day}';
  Widget row(String l, String val) => Card(child: ListTile(title: Text(l), trailing: Text(val, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))));

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('التقارير')),
        body: ListView(padding: const EdgeInsets.all(12), children: [
          Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: () => pick(true), icon: const Icon(Icons.date_range), label: Text('من ${s(a)}'))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(onPressed: () => pick(false), icon: const Icon(Icons.date_range), label: Text('إلى ${s(b)}'))),
          ]),
          const SizedBox(height: 12),
          row('عدد الفواتير', '${r['c'] ?? 0}'),
          row('إجمالي المبيعات', fmt(v(r['t']))),
          row('إجمالي الخصومات', fmt(v(r['d']))),
          row('صافي الربح', fmt(v(r['p']))),
        ]),
      );
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsState();
}

class _SettingsState extends State<SettingsPage> {
  final shop = TextEditingController(), cur = TextEditingController();
  int width = 384;
  String? pname;
  List<BluetoothInfo> devs = [];
  SharedPreferences? sp;

  @override
  void initState() {
    super.initState();
    init();
  }

  void snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> init() async {
    sp = await SharedPreferences.getInstance();
    setState(() {
      shop.text = sp!.getString('shop') ?? '';
      cur.text = sp!.getString('cur') ?? 'دينار';
      width = sp!.getInt('width') ?? 384;
      pname = sp!.getString('pname');
    });
  }

  Future<void> save() async {
    await sp!.setString('shop', shop.text);
    await sp!.setString('cur', cur.text);
    await sp!.setInt('width', width);
    if (mounted) snack('تم الحفظ');
  }

  Future<void> loadDevs() async {
    final l = await Printer.paired();
    if (!mounted) return;
    setState(() => devs = l);
    if (l.isEmpty) snack('لا توجد طابعات مقترنة. اقترن بالطابعة أولاً من إعدادات بلوتوث الجهاز');
  }

  Future<void> choose(BluetoothInfo i) async {
    await sp!.setString('mac', i.macAdress);
    await sp!.setString('pname', i.name);
    final ok = await Printer.connect(i.macAdress);
    if (!mounted) return;
    setState(() => pname = i.name);
    snack(ok ? 'تم الاتصال بالطابعة' : 'تعذر الاتصال، تأكد أن الطابعة تعمل');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الإعدادات')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          TextField(controller: shop, decoration: const InputDecoration(labelText: 'اسم المحل', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: cur, decoration: const InputDecoration(labelText: 'العملة', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            value: width,
            decoration: const InputDecoration(labelText: 'عرض ورق الطابعة', border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: 384, child: Text('58 مم')),
              DropdownMenuItem(value: 576, child: Text('80 مم')),
            ],
            onChanged: (x) => setState(() => width = x ?? 384),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: save, child: const Text('حفظ')),
          const Divider(height: 32),
          Text('الطابعة الحالية: ${pname ?? 'غير محددة'}', style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 8),
          OutlinedButton.icon(onPressed: loadDevs, icon: const Icon(Icons.bluetooth), label: const Text('اختيار طابعة بلوتوث')),
          for (final x in devs) ListTile(title: Text(x.name), subtitle: Text(x.macAdress), onTap: () => choose(x)),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            onPressed: () async {
              final ok = await Printer.testPrint();
              if (mounted) snack(ok ? 'تمت الطباعة التجريبية' : 'فشلت الطباعة، راجع الاتصال');
            },
            icon: const Icon(Icons.print),
            label: const Text('طباعة تجريبية'),
          ),
        ]),
      );
}
