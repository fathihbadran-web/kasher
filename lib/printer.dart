import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'db.dart';

class _R {
  final String a, b;
  final bool bold, center;
  _R(this.a, [this.b = '', this.bold = false, this.center = false]);
}

class Printer {
  static Future<List<BluetoothInfo>> paired() async {
    await [Permission.bluetoothConnect, Permission.bluetoothScan].request();
    return PrintBluetoothThermal.pairedBluetooths;
  }

  static Future<bool> connect(String mac) => PrintBluetoothThermal.connect(macPrinterAddress: mac);

  static Future<bool> printSale(int id, List<M> lines, double discount, double total) async {
    final sp = await SharedPreferences.getInstance();
    final cur = sp.getString('cur') ?? 'دينار';
    final dash = _R('-' * 32, '', false, true);
    final rows = <_R>[
      _R(sp.getString('shop') ?? 'المتجر', '', true, true),
      _R('فاتورة رقم $id', '', false, true),
      _R(DateTime.now().toString().substring(0, 16), '', false, true),
      dash,
      for (final l in lines) _R('${l['name']} × ${n(v(l['qty']))}', fmt(v(l['price']) * v(l['qty']))),
      dash,
      if (discount > 0) _R('الخصم', fmt(discount)),
      _R('الإجمالي', '${fmt(total)} $cur', true),
      _R('شكراً لزيارتكم', '', false, true),
    ];
    return _send(sp, rows);
  }

  static Future<bool> testPrint() async {
    final sp = await SharedPreferences.getInstance();
    return _send(sp, [_R('اختبار الطباعة', '', true, true), _R('الطباعة العربية تعمل بشكل سليم', '', false, true), _R('صنف تجريبي × 2', '20.00')]);
  }

  static Future<bool> _send(SharedPreferences sp, List<_R> rows) async {
    final mac = sp.getString('mac');
    if (mac == null) return false;
    try {
      if (!await PrintBluetoothThermal.connectionStatus && !await connect(mac)) return false;
      return await PrintBluetoothThermal.writeBytes(await _bytes(rows, sp.getInt('width') ?? 384));
    } catch (_) {
      return false;
    }
  }

  static Future<List<int>> _bytes(List<_R> rows, int w) async {
    TextPainter tp(String t, bool bold, double width, TextAlign al) => TextPainter(
          text: TextSpan(text: t, style: TextStyle(color: Colors.black, fontSize: 24, fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          textDirection: TextDirection.rtl,
          textAlign: al,
        )..layout(minWidth: width, maxWidth: width);

    final items = <(TextPainter, double, double)>[];
    double y = 8;
    for (final r in rows) {
      if (r.b.isEmpty) {
        final p = tp(r.a, r.bold, w.toDouble(), r.center ? TextAlign.center : TextAlign.right);
        items.add((p, 0, y));
        y += p.height + 4;
      } else {
        final l = tp(r.b, r.bold, w * 0.35, TextAlign.left);
        final rt = tp(r.a, r.bold, w * 0.65, TextAlign.right);
        items.add((l, 0, y));
        items.add((rt, w * 0.35, y));
        y += (l.height > rt.height ? l.height : rt.height) + 4;
      }
    }
    final h = (y + 8).ceil();
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    c.drawRect(Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), Paint()..color = Colors.white);
    for (final it in items) {
      it.$1.paint(c, Offset(it.$2, it.$3));
    }
    final im = await rec.endRecording().toImage(w, h);
    final data = (await im.toByteData(format: ui.ImageByteFormat.rawRgba))!;

    final wb = w ~/ 8;
    final out = <int>[0x1B, 0x40];
    for (var y0 = 0; y0 < h; y0 += 128) {
      final cnt = (h - y0) < 128 ? h - y0 : 128;
      out.addAll([0x1D, 0x76, 0x30, 0x00, wb & 255, wb >> 8, cnt & 255, cnt >> 8]);
      for (var yy = y0; yy < y0 + cnt; yy++) {
        for (var xb = 0; xb < wb; xb++) {
          var byte = 0;
          for (var bit = 0; bit < 8; bit++) {
            final i = (yy * w + xb * 8 + bit) * 4;
            final lum = data.getUint8(i) * 0.3 + data.getUint8(i + 1) * 0.59 + data.getUint8(i + 2) * 0.11;
            if (lum < 140) byte |= 0x80 >> bit;
          }
          out.add(byte);
        }
      }
    }
    out.addAll([0x1B, 0x64, 0x04]);
    return out;
  }
}
