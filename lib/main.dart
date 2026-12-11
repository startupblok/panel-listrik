import 'dart:async';
import 'package:flutter/material.dart';
import 'panel_painter.dart';
import 'sim_state.dart';

void main() => runApp(const PanelApp());

class PanelApp extends StatelessWidget {
  const PanelApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Panel Listrik',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E4A6B)),
        useMaterial3: true,
      ),
      home: const PanelPage(),
    );
  }
}

class PanelPage extends StatefulWidget {
  const PanelPage({super.key});
  @override
  State<PanelPage> createState() => _PanelPageState();
}

class _PanelPageState extends State<PanelPage> {
  final SimState s = SimState();
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      setState(() => s.step(0.1));
    });
  }
  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Simulasi Panel Listrik'),
        backgroundColor: const Color(0xFF2E4A6B),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: SegmentedButton<Project>(
              segments: [
                for (final p in Project.values)
                  ButtonSegment(value: p, label: Text(p.label)),
              ],
              selected: {s.project},
              onSelectionChanged: (sel) => setState(() {
                s.project = sel.first;
                s.stop();
              }),
            ),
          ),
          Expanded(
            child: InteractiveViewer(
              minScale: 0.4,
              maxScale: 4,
              boundaryMargin: const EdgeInsets.all(120),
              child: Center(
                child: CustomPaint(
                  size: PanelPainter.size,
                  painter: PanelPainter(s),
                ),
              ),
            ),
          ),
          _statusBar(),
          _controls(),
        ],
      ),
    );
  }
  Widget _statusBar() {
    return Container(
      width: double.infinity,
      color: const Color(0xFF1E2A36),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Text(
        '${s.voltage.round()} V   ${s.current.toStringAsFixed(1)} A   '
        '|   ${s.statusText}',
        style: const TextStyle(
          color: Color(0xFF9FD66B),
          fontFamily: 'monospace',
          fontSize: 14,
        ),
      ),
    );
  }
  Widget _controls() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            _btn(s.mccbOn ? 'MCCB OFF' : 'MCCB ON', Colors.blueGrey,
                () => s.mccbOn = !s.mccbOn),
            _btn('START', Colors.green, s.start),
            _btn('STOP', Colors.red, s.stop),
            if (s.project == Project.reverser)
              _btn('MUNDUR', Colors.indigo, s.reverse),
            if (s.project == Project.pump) ...[
              _btn(s.autoMode ? 'AUTO' : 'MANUAL', Colors.teal,
                  () => s.autoMode = !s.autoMode),
              _btn(s.inflow ? 'Inflow ON' : 'Inflow OFF', Colors.blue,
                  () => s.inflow = !s.inflow),
            ],
            _btn('TRIP TOR', Colors.orange, () => s.overloadTrip = true),
            _btn('RESET', Colors.grey.shade700, () {
              s.overloadTrip = false;
              s.estop = false;
            }),
            _btn(s.estop ? 'E-STOP AKTIF' : 'E-STOP', Colors.red.shade900,
                () => s.estop = true),
          ],
        ),
      ),
    );
  }
  Widget _btn(String label, Color color, VoidCallback action) {
    return FilledButton(
      style: FilledButton.styleFrom(backgroundColor: color),
      onPressed: () => setState(action),
      child: Text(label),
    );
  }
}
