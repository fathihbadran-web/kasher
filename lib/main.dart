import 'package:flutter/material.dart';
import 'more.dart';
import 'products.dart';
import 'sales.dart';

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'كاشير',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.indigo),
        builder: (c, w) => Directionality(textDirection: TextDirection.rtl, child: w!),
        home: const Home(),
      );
}

class Home extends StatelessWidget {
  const Home({super.key});
  Widget tile(BuildContext c, String t, IconData i, Widget page) => Card(
        child: InkWell(
          onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => page)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(i, size: 52, color: Theme.of(c).colorScheme.primary),
            const SizedBox(height: 8),
            Text(t, style: const TextStyle(fontSize: 18)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('كاشير')),
        body: GridView.count(
          crossAxisCount: 2,
          padding: const EdgeInsets.all(12),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          children: [
            tile(context, 'المبيعات', Icons.shopping_cart, const SalesPage()),
            tile(context, 'المنتجات', Icons.inventory_2, const ProductsPage()),
            tile(context, 'التقارير', Icons.bar_chart, const ReportsPage()),
            tile(context, 'الإعدادات', Icons.settings, const SettingsPage()),
          ],
        ),
      );
}
