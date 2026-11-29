import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'db.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});
  @override
  State<ScanPage> createState() => _ScanState();
}

class _ScanState extends State<ScanPage> {
  bool done = false;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('مسح الباركود')),
        body: MobileScanner(onDetect: (cap) {
          if (done || cap.barcodes.isEmpty) return;
          final code = cap.barcodes.first.rawValue;
          if (code == null) return;
          done = true;
          Navigator.pop(context, code);
        }),
      );
}

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});
  @override
  State<ProductsPage> createState() => _ProductsState();
}

class _ProductsState extends State<ProductsPage> {
  String q = '';
  List<M> items = [];
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final r = await DB.products(q);
    if (mounted) setState(() => items = r);
  }

  Future<void> edit(M? p) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => ProductForm(p)));
    load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('المنتجات')),
        floatingActionButton: FloatingActionButton(onPressed: () => edit(null), child: const Icon(Icons.add)),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: TextField(
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'بحث بالاسم أو الباركود', border: OutlineInputBorder()),
              onChanged: (t) {
                q = t;
                load();
              },
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: items.length,
              itemBuilder: (c, i) {
                final p = items[i];
                return ListTile(
                  title: Text('${p['name']}'),
                  subtitle: Text('السعر ${fmt(v(p['price']))}   |   الكمية ${n(v(p['qty']))}'),
                  onTap: () => edit(p),
                );
              },
            ),
          ),
        ]),
      );
}

class ProductForm extends StatefulWidget {
  final M? p;
  const ProductForm(this.p, {super.key});
  @override
  State<ProductForm> createState() => _FormState();
}

class _FormState extends State<ProductForm> {
  late final name = TextEditingController(text: widget.p?['name'] ?? '');
  late final code = TextEditingController(text: widget.p?['barcode'] ?? '');
  late final price = TextEditingController(text: widget.p == null ? '' : n(v(widget.p!['price'])));
  late final cost = TextEditingController(text: widget.p == null ? '' : n(v(widget.p!['cost'])));
  late final qty = TextEditingController(text: widget.p == null ? '' : n(v(widget.p!['qty'])));

  Widget f(String l, TextEditingController c, {bool num = true, Widget? suffix}) => Padding(
        padding: const EdgeInsets.all(8),
        child: TextField(
          controller: c,
          keyboardType: num ? const TextInputType.numberWithOptions(decimal: true) : null,
          decoration: InputDecoration(labelText: l, border: const OutlineInputBorder(), suffixIcon: suffix),
        ),
      );

  Future<void> save() async {
    if (name.text.trim().isEmpty) return;
    await DB.saveProduct({
      if (widget.p != null) 'id': widget.p!['id'],
      'name': name.text.trim(),
      'barcode': code.text.trim(),
      'price': d(price.text),
      'cost': d(cost.text),
      'qty': d(qty.text),
    });
    if (mounted) Navigator.pop(context);
  }

  Future<void> del() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(title: const Text('حذف المنتج؟'), actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
        TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('حذف')),
      ]),
    );
    if (ok == true) {
      await DB.delProduct(widget.p!['id']);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.p == null ? 'منتج جديد' : 'تعديل منتج'), actions: [
          if (widget.p != null) IconButton(onPressed: del, icon: const Icon(Icons.delete)),
        ]),
        body: ListView(padding: const EdgeInsets.all(8), children: [
          f('اسم المنتج', name, num: false),
          f('الباركود', code, num: false,
              suffix: IconButton(
                icon: const Icon(Icons.qr_code_scanner),
                onPressed: () async {
                  final r = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const ScanPage()));
                  if (r != null) setState(() => code.text = r);
                },
              )),
          f('سعر البيع', price),
          f('سعر الشراء', cost),
          f('الكمية', qty),
          Padding(padding: const EdgeInsets.all(8), child: FilledButton(onPressed: save, child: const Text('حفظ'))),
        ]),
      );
}
