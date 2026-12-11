import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'sim_state.dart';

/// Menggambar panel listrik realistis di canvas 1040x700:
/// interior enclosure (kiri) + pintu panel terbuka (kanan) + motor
/// di bawah. Semua komponen digambar vektor original.
class PanelPainter extends CustomPainter {
  PanelPainter(this.s);
  final SimState s;

  static const size = Size(1040, 700);

  // Warna kabel per fasa + netral + PE.
  static const cL1 = Color(0xFFB03030);
  static const cL2 = Color(0xFFD9A514);
  static const cL3 = Color(0xFF2456A6);
  static const cN = Color(0xFF222222);
  static const cPE = Color(0xFF3E9B4F);

  Paint _p(Color c, [double w = 1]) => Paint()
    ..color = c
    ..strokeWidth = w
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  Paint _f(Color c) => Paint()..color = c;

  void _rr(Canvas c, Rect r, Color fill, [double rad = 4, Color? edge]) {
    final shape = RRect.fromRectAndRadius(r, Radius.circular(rad));
    c.drawRRect(shape, _f(fill));
    c.drawRRect(shape, _p(edge ?? Colors.black54, 1.2));
  }

  void _txt(Canvas c, String t, Offset o, double fs,
      [Color col = Colors.black87, bool bold = false]) {
    final tp = TextPainter(
      text: TextSpan(
          text: t,
          style: TextStyle(
              fontSize: fs,
              color: col,
              fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, o - Offset(tp.width / 2, tp.height / 2));
  }

  void _screw(Canvas c, Offset o, [double r = 4]) {
    c.drawCircle(o, r, _f(const Color(0xFFB9BEC4)));
    c.drawCircle(o, r, _p(Colors.black45));
    c.drawLine(o + Offset(-r * .7, 0), o + Offset(r * .7, 0),
        _p(Colors.black54, 1.4));
  }

  void _wire(Canvas c, List<Offset> pts, Color col, [double w = 2.4]) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final pt in pts.skip(1)) {
      path.lineTo(pt.dx, pt.dy);
    }
    c.drawPath(path, _p(col, w));
  }

  /// Kabel 3 fasa + N dari titik a turun/naik ke titik b (rute siku).
  void _cable3(Canvas c, double x1, double y1, double x2, double y2) {
    const cols = [cL1, cL2, cL3, cN];
    for (var i = 0; i < 4; i++) {
      final dx = (i - 1.5) * 5.0;
      _wire(c, [
        Offset(x1 + dx, y1),
        Offset(x1 + dx, (y1 + y2) / 2),
        Offset(x2 + dx, (y1 + y2) / 2),
        Offset(x2 + dx, y2),
      ], cols[i], 2.2);
    }
  }

  void _duct(Canvas c, Rect r) {
    _rr(c, r, const Color(0xFF9AA1A8), 2);
    final horiz = r.width > r.height;
    for (var d = 8.0; d < (horiz ? r.width : r.height) - 4; d += 11) {
      if (horiz) {
        c.drawLine(Offset(r.left + d, r.top + 3),
            Offset(r.left + d, r.bottom - 3), _p(Colors.black38, 2));
      } else {
        c.drawLine(Offset(r.left + 3, r.top + d),
            Offset(r.right - 3, r.top + d), _p(Colors.black38, 2));
      }
    }
  }

  void _dinRail(Canvas c, double x, double y, double w) {
    _rr(c, Rect.fromLTWH(x, y, w, 12), const Color(0xFFC7CCD1), 1);
    c.drawLine(Offset(x, y + 6), Offset(x + w, y + 6),
        _p(Colors.black26, 2));
  }

  // ---------- Komponen interior ----------
  void _mccb(Canvas c, double x, double y, bool on, String label) {
    _rr(c, Rect.fromLTWH(x, y, 92, 96), const Color(0xFF2B2E33), 5);
    for (var i = 0; i < 3; i++) {
      _screw(c, Offset(x + 18 + i * 28, y + 12), 5);
      _screw(c, Offset(x + 18 + i * 28, y + 84), 5);
    }
    _txt(c, 'MCCB 100A', Offset(x + 46, y + 30), 11, Colors.white70, true);
    // Lever
    final ly = on ? y + 44 : y + 62;
    _rr(c, Rect.fromLTWH(x + 36, ly, 20, 24),
        on ? const Color(0xFFC0392B) : const Color(0xFF555B61), 3);
    _txt(c, on ? 'I' : 'O', Offset(x + 46, ly + 12), 12, Colors.white, true);
    _txt(c, label, Offset(x + 46, y + 108), 12, Colors.black87, true);
  }

  void _mcbRow(Canvas c, double x, double y, int n, bool on) {
    for (var i = 0; i < n; i++) {
      final bx = x + i * 34.0;
      _rr(c, Rect.fromLTWH(bx, y, 30, 78), const Color(0xFFE8EAEC), 3);
      _rr(c, Rect.fromLTWH(bx + 8, on ? y + 26 : y + 42, 14, 20),
          const Color(0xFF2B2E33), 2);
      _txt(c, 'C${[16, 10, 6, 6][i % 4]}', Offset(bx + 15, y + 14), 9);
      _screw(c, Offset(bx + 15, y + 70), 3.5);
    }
  }

  void _plc(Canvas c, double x, double y) {
    _rr(c, Rect.fromLTWH(x, y, 150, 96), const Color(0xFF3A4048), 5);
    _rr(c, Rect.fromLTWH(x + 10, y + 10, 74, 34),
        s.power ? const Color(0xFF9FD66B) : const Color(0xFF6B7263), 2);
    _txt(c, s.power ? 'RUN' : 'STOP', Offset(x + 47, y + 22), 12,
        Colors.black87, true);
    _txt(c, s.statusText.split(' ').first, Offset(x + 47, y + 37), 9);
    // LED I/O
    final inputs = [s.mccbOn, !s.estop, s.anyMotor, s.level > .6];
    final outputs = [s.pump1 || s.line, s.pump2 || s.delta, s.star, false];
    for (var i = 0; i < 4; i++) {
      c.drawCircle(Offset(x + 98 + i * 13, y + 18), 4,
          _f(inputs[i] && s.power ? Colors.greenAccent : Colors.black38));
      c.drawCircle(Offset(x + 98 + i * 13, y + 36), 4,
          _f(outputs[i] && s.power ? Colors.amber : Colors.black38));
    }
    _txt(c, 'I', Offset(x + 92, y + 18), 8, Colors.white70);
    _txt(c, 'Q', Offset(x + 92, y + 36), 8, Colors.white70);
    for (var i = 0; i < 8; i++) {
      _screw(c, Offset(x + 14 + i * 17.5, y + 84), 3.5);
    }
    _txt(c, 'PLC -KF1', Offset(x + 75, y + 108), 12, Colors.black87, true);
  }

  void _contactor(Canvas c, double x, double y, String label, bool on) {
    _rr(c, Rect.fromLTWH(x, y, 78, 104), const Color(0xFFD8DBDE), 4);
    _rr(c, Rect.fromLTWH(x, y, 78, 30), const Color(0xFF2E4A6B), 4);
    const terms = ['1L1', '3L2', '5L3'];
    const terms2 = ['2T1', '4T2', '6T3'];
    for (var i = 0; i < 3; i++) {
      _screw(c, Offset(x + 16 + i * 23, y + 15), 5);
      _txt(c, terms[i], Offset(x + 16 + i * 23, y + 38), 8);
      _screw(c, Offset(x + 16 + i * 23, y + 90), 5);
      _txt(c, terms2[i], Offset(x + 16 + i * 23, y + 76), 8);
    }
    // Jendela indikator + koil A1-A2
    _rr(c, Rect.fromLTWH(x + 26, y + 46, 26, 16),
        on ? const Color(0xFFC0392B) : const Color(0xFF8A9096), 2);
    _txt(c, on ? 'ON' : 'OFF', Offset(x + 39, y + 54), 9, Colors.white, true);
    _screw(c, Offset(x + 10, y + 54), 3.5);
    _screw(c, Offset(x + 68, y + 54), 3.5);
    _txt(c, 'A1', Offset(x + 10, y + 66), 7);
    _txt(c, 'A2', Offset(x + 68, y + 66), 7);
    _txt(c, label, Offset(x + 39, y + 116), 12, Colors.black87, true);
  }

  void _overload(Canvas c, double x, double y, bool trip) {
    _rr(c, Rect.fromLTWH(x, y, 70, 66), const Color(0xFFB9BEC4), 4);
    c.drawCircle(Offset(x + 24, y + 28), 13, _f(Colors.white));
    c.drawCircle(Offset(x + 24, y + 28), 13, _p(Colors.black54));
    final a = -2.2 + (trip ? 1.4 : 0.7);
    c.drawLine(Offset(x + 24, y + 28),
        Offset(x + 24 + 10 * math.cos(a), y + 28 + 10 * math.sin(a)),
        _p(Colors.red, 2.4));
    _rr(c, Rect.fromLTWH(x + 46, y + 16, 16, 22),
        trip ? Colors.red : const Color(0xFF555B61), 2);
    _txt(c, 'TOR 28A', Offset(x + 35, y + 54), 9, Colors.black87, true);
  }

  void _terminalStrip(Canvas c, double x, double y, int n) {
    for (var i = 0; i < n; i++) {
      final bx = x + i * 26.0;
      final pe = i == n - 1;
      _rr(c, Rect.fromLTWH(bx, y, 23, 52),
          pe ? const Color(0xFFD9EAD3) : const Color(0xFFE8EAEC), 2);
      _screw(c, Offset(bx + 11, y + 12), 4);
      _screw(c, Offset(bx + 11, y + 40), 4);
      _txt(c, pe ? 'PE' : '${i + 1}', Offset(bx + 11, y + 26), 8);
    }
    _txt(c, '-X1', Offset(x + n * 13, y + 64), 11, Colors.black87, true);
  }

  // ---------- Komponen pintu panel ----------
  void _meter(Canvas c, double x, double y, String unit, double frac) {
    _rr(c, Rect.fromLTWH(x, y, 86, 86), const Color(0xFF2B2E33), 5);
    _rr(c, Rect.fromLTWH(x + 7, y + 7, 72, 72), Colors.white, 3);
    for (var i = 0; i <= 6; i++) {
      final a = math.pi * (0.78 + i * 0.24);
      final o = Offset(x + 43, y + 62);
      c.drawLine(o + Offset(30 * math.cos(a), 30 * math.sin(a)),
          o + Offset(35 * math.cos(a), 35 * math.sin(a)),
          _p(Colors.black87, 1.6));
    }
    final a = math.pi * (0.78 + frac.clamp(0, 1) * 1.44);
    final o = Offset(x + 43, y + 62);
    c.drawLine(o, o + Offset(32 * math.cos(a), 32 * math.sin(a)),
        _p(Colors.red, 2.4));
    c.drawCircle(o, 4, _f(Colors.black87));
    _txt(c, unit, Offset(x + 43, y + 74), 11, Colors.black87, true);
  }

  void _lamp(Canvas c, Offset o, Color col, bool on, String label) {
    c.drawCircle(o, 17, _f(const Color(0xFF2B2E33)));
    c.drawCircle(o, 13, _f(on ? col : col.withOpacity(.28)));
    if (on) {
      c.drawCircle(o, 21, _p(col.withOpacity(.45), 5));
      c.drawCircle(o + const Offset(-4, -4), 4,
          _f(Colors.white.withOpacity(.8)));
    }
    _txt(c, label, o + const Offset(0, 30), 10, Colors.black87, true);
  }

  void _button(Canvas c, Offset o, Color col, String label) {
    c.drawCircle(o, 19, _f(const Color(0xFF2B2E33)));
    c.drawCircle(o, 15, _f(col));
    c.drawCircle(o + const Offset(-5, -5), 5,
        _f(Colors.white.withOpacity(.35)));
