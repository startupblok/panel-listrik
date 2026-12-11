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
    _txt(c, label, o + const Offset(0, 32), 10, Colors.black87, true);
  }

  void _selector(Canvas c, Offset o, bool auto) {
    c.drawCircle(o, 19, _f(const Color(0xFF2B2E33)));
    final a = auto ? -0.7 : 0.7;
    c.drawLine(o, o + Offset(15 * math.sin(a), -15 * math.cos(a)),
        _p(Colors.white, 6));
    _txt(c, auto ? 'AUTO' : 'MAN', o + const Offset(0, 32), 10,
        Colors.black87, true);
  }

  void _estop(Canvas c, Offset o, bool active) {
    _rr(c, Rect.fromCenter(center: o, width: 64, height: 64),
        const Color(0xFFF2C200), 6);
    c.drawCircle(o, 21, _f(const Color(0xFF8E1F1F)));
    c.drawCircle(o, 17, _f(active ? Colors.red : const Color(0xFFC0392B)));
    _txt(c, 'STOP', o, 9, Colors.white, true);
    _txt(c, 'EMERGENCY', o + const Offset(0, 44), 9, Colors.black87, true);
  }

  // ---------- Motor & beban ----------
  void _motor(Canvas c, double x, double y, bool run, String label) {
    // Kaki + bodi bersirip
    _rr(c, Rect.fromLTWH(x + 14, y + 74, 26, 12), const Color(0xFF4A5058), 2);
    _rr(c, Rect.fromLTWH(x + 96, y + 74, 26, 12), const Color(0xFF4A5058), 2);
    _rr(c, Rect.fromLTWH(x + 18, y + 18, 100, 60),
        const Color(0xFF5D7A96), 10);
    for (var i = 0; i < 9; i++) {
      c.drawLine(Offset(x + 28 + i * 10, y + 22),
          Offset(x + 28 + i * 10, y + 74), _p(Colors.black26, 3));
    }
    // Terminal box + nameplate
    _rr(c, Rect.fromLTWH(x + 48, y, 44, 24), const Color(0xFF42586E), 3);
    _rr(c, Rect.fromLTWH(x + 52, y + 34, 36, 22),
        const Color(0xFFF2C200), 2);
    _txt(c, '400V', Offset(x + 70, y + 41), 8, Colors.black87, true);
    _txt(c, '11kW', Offset(x + 70, y + 51), 8);
    // Kipas belakang + poros berputar
    c.drawCircle(Offset(x + 132, y + 48), 24, _f(const Color(0xFF42586E)));
    c.drawCircle(Offset(x + 132, y + 48), 24, _p(Colors.black45));
    final a = run ? s.tick * 14 : 0.6;
    for (var i = 0; i < 3; i++) {
      final ang = a + i * 2.09;
      c.drawLine(
          Offset(x + 132, y + 48),
          Offset(x + 132 + 19 * math.cos(ang), y + 48 + 19 * math.sin(ang)),
          _p(Colors.white70, 5));
    }
    c.drawRect(Rect.fromLTWH(x - 18, y + 43, 20, 10),
        _f(const Color(0xFFB9BEC4)));
    _txt(c, label, Offset(x + 68, y + 100), 13, Colors.black87, true);
    if (run) {
      _txt(c, 'RUN', Offset(x + 132, y + 100), 11, Colors.green.shade800,
          true);
    }
  }

  void _floatSwitch(Canvas c, double x, double y, bool up, String label) {
    _wire(c, [Offset(x, y - 46), Offset(x, y)], cN, 3);
    _rr(c, Rect.fromLTWH(x - 11, y, 22, 34),
        up ? const Color(0xFF2456A6) : const Color(0xFF7FA8D9), 9);
    _txt(c, label, Offset(x + 30, y + 17), 11, Colors.black87, true);
  }

  @override
  void paint(Canvas c, Size size) {
    // Latar kertas titik-titik ala editor panel.
    c.drawRect(Offset.zero & size, _f(const Color(0xFFF4F4F2)));
    for (var x = 14.0; x < size.width; x += 28) {
      for (var y = 14.0; y < size.height; y += 28) {
        c.drawCircle(Offset(x, y), 1.6, _f(Colors.black26));
      }
    }
    _interior(c);
    _door(c);
    _loads(c);
  }

  void _interior(Canvas c) {
    final box = Rect.fromLTWH(24, 24, 496, 478);
    _rr(c, box, const Color(0xFF8A9096), 6); // dinding enclosure
    _rr(c, box.deflate(12), const Color(0xFFC9CDD1), 4); // mounting plate
    _txt(c, '${s.project.label.toUpperCase()}  700x500',
        const Offset(272, 14), 12, Colors.black54, true);
    for (final o in [
      const Offset(44, 44), const Offset(500, 44),
      const Offset(44, 482), const Offset(500, 482)
    ]) {
      _screw(c, o, 5);
    }
    // Wire duct keliling + antar baris
    _duct(c, const Rect.fromLTWH(44, 48, 456, 26));
    _duct(c, const Rect.fromLTWH(44, 196, 456, 26));
    _duct(c, const Rect.fromLTWH(44, 352, 456, 26));
    _duct(c, const Rect.fromLTWH(44, 48, 26, 330));
    _duct(c, const Rect.fromLTWH(474, 48, 26, 330));

    // Baris 1: MCCB, MCB, PLC
    _dinRail(c, 82, 116, 400);
    _mccb(c, 86, 84, s.mccbOn, '-Q1');
    _mcbRow(c, 196, 92, 3, s.mccbOn);
    _plc(c, 316, 84);
    _cable3(c, 132, 84, 132, 58);
    _cable3(c, 240, 92, 240, 58);

    // Baris 2: kontaktor sesuai proyek
    _dinRail(c, 82, 268, 400);
    final (labels, states) = switch (s.project) {
      Project.pump => (['KM1 P1', 'KM2 P2'], [s.pump1, s.pump2]),
      Project.starDelta =>
        (['KM1 LINE', 'KM2 DELTA', 'KM3 STAR'], [s.line, s.delta, s.star]),
      Project.reverser => (['KM1 MAJU', 'KM2 MUNDUR'], [s.direction == 1, s.direction == -1]),
    };
    for (var i = 0; i < labels.length; i++) {
      final x = 96.0 + i * 104;
      _contactor(c, x, 232, labels[i], states[i] && s.power);
      _cable3(c, x + 39, 232, x + 39, 210);
      _cable3(c, x + 39, 336, x + 39, 362);
    }
    _overload(c, 408, 248, s.overloadTrip);
    _txt(c, '-F2', const Offset(443, 330), 12, Colors.black87, true);

    // Baris 3: terminal strip + kabel keluar bawah
    _dinRail(c, 82, 420, 400);
    _terminalStrip(c, 96, 396, 10);
    _cable3(c, 140, 448, 140, 502);
    _cable3(c, 300, 448, 300, 502);
    _wire(c, [const Offset(330, 448), const Offset(330, 502)], cPE, 3);
    // Label peringatan
    _rr(c, const Rect.fromLTWH(392, 400, 84, 52),
        const Color(0xFFF2C200), 3);
    _txt(c, '⚡ 400 V', const Offset(434, 418), 14, Colors.black87, true);
    _txt(c, 'BAHAYA', const Offset(434, 438), 10, Colors.black87, true);
  }

  void _door(Canvas c) {
    final box = Rect.fromLTWH(536, 24, 480, 478);
    _rr(c, box, const Color(0xFF8A9096), 6);
    _rr(c, box.deflate(12), const Color(0xFFB7BCC1), 4);
    // Engsel + latch
    for (final y in [90.0, 250.0, 410.0]) {
      _rr(c, Rect.fromLTWH(528, y, 16, 44), const Color(0xFF555B61), 3);
    }
    _rr(c, const Rect.fromLTWH(992, 244, 14, 40),
        const Color(0xFF555B61), 3);

    final run1 = switch (s.project) {
      Project.pump => s.pump1,
      Project.starDelta => s.star,
      Project.reverser => s.direction == 1,
    };
    final run2 = switch (s.project) {
      Project.pump => s.pump2,
      Project.starDelta => s.delta,
      Project.reverser => s.direction == -1,
    };
    final name1 = switch (s.project) {
      Project.pump => 'POMPA 1',
      Project.starDelta => 'STAR',
      Project.reverser => 'MAJU',
    };
    final name2 = switch (s.project) {
      Project.pump => 'POMPA 2',
      Project.starDelta => 'DELTA',
      Project.reverser => 'MUNDUR',
    };

    // Baris lampu pilot
    _lamp(c, const Offset(640, 84), Colors.red, s.mccbOn, 'POWER');
    _lamp(c, const Offset(776, 84), Colors.green, run1 && s.power, name1);
    _lamp(c, const Offset(912, 84), Colors.green, run2 && s.power, name2);
    _lamp(c, const Offset(640, 168), Colors.amber,
        s.overloadTrip, 'TRIP');
    _lamp(c, const Offset(776, 168), Colors.amber,
        s.project == Project.pump && s.level > .85, 'LEVEL HI');
    _lamp(c, const Offset(912, 168), Colors.blue,
        s.project == Project.pump && s.level < .25, 'LEVEL LO');

    // Meteran
    _meter(c, 596, 222, 'V', s.voltage / 500);
    _meter(c, 870, 222, 'A', s.current / 40);
    _selector(c, const Offset(776, 265), s.autoMode);

    // Tombol-tombol
    _button(c, const Offset(640, 356), const Color(0xFF2E9E4F), 'START');
    _button(c, const Offset(776, 356), const Color(0xFFC0392B), 'STOP');
    _button(c, const Offset(912, 356), const Color(0xFF2B2E33),
        s.project == Project.reverser ? 'MUNDUR' : 'RESET');
    _estop(c, const Offset(776, 448), s.estop);
  }

  void _loads(Canvas c) {
    switch (s.project) {
      case Project.pump:
        _wire(c, [const Offset(140, 502), const Offset(140, 548),
          const Offset(150, 548)], cN, 7);
        _wire(c, [const Offset(300, 502), const Offset(300, 548),
          const Offset(410, 548)], cN, 7);
        _motor(c, 84, 548, s.pump1 && s.power, '-M1 POMPA 1');
        _motor(c, 344, 548, s.pump2 && s.power, '-M2 POMPA 2');
        // Tangki + level + float switch
        final tank = Rect.fromLTWH(640, 530, 300, 140);
        _rr(c, tank, const Color(0xFFE3EEF7), 6);
        final h = tank.height * s.level;
        c.drawRect(Rect.fromLTWH(tank.left + 3, tank.bottom - h,
            tank.width - 6, h - 3), _f(const Color(0xFF5B9BD5)));
        _floatSwitch(c, 700, 560, s.level > .6, '-B3 LSH');
        _floatSwitch(c, 880, 610, s.level > .25, '-B4 LSL');
        _txt(c, 'TANGKI ${(s.level * 100).round()}%',
            const Offset(790, 652), 13, Colors.black87, true);
      case Project.starDelta:
        _wire(c, [const Offset(220, 502), const Offset(220, 548)], cN, 7);
        _motor(c, 154, 548, s.line && s.power, '-M1 MOTOR 11kW');
        _txt(c, s.star && s.power
            ? 'STAR ${s.starTimer.toStringAsFixed(1)}s'
            : s.delta && s.power ? 'DELTA' : '',
            const Offset(560, 600), 26, Colors.black54, true);
      case Project.reverser:
        _wire(c, [const Offset(220, 502), const Offset(220, 548)], cN, 7);
        _motor(c, 154, 548, s.direction != 0, '-M1 MOTOR');
        // Rel beban + limit switch
        _rr(c, const Rect.fromLTWH(520, 618, 420, 14),
            const Color(0xFF8A9096), 3);
        _rr(c, Rect.fromLTWH(520 + s.position * 356, 566, 64, 52),
            const Color(0xFF5D7A96), 5);
        _txt(c, 'BEBAN', Offset(552 + s.position * 356, 592), 12,
            Colors.white, true);
        _txt(c, 'LS1', const Offset(532, 652), 12, Colors.black87, true);
        _txt(c, 'LS2', const Offset(928, 652), 12, Colors.black87, true);
    }
  }

  @override
  bool shouldRepaint(PanelPainter old) => true;
}
