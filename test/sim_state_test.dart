import 'package:flutter_test/flutter_test.dart';
import 'package:panel_listrik/sim_state.dart';
void main() {
  test('star-delta pindah ke delta setelah timer habis', () {
    final s = SimState()..project = Project.starDelta;
    s.start();
    expect(s.star, isTrue);
    for (var i = 0; i < 60; i++) {
      s.step(0.1);
    }
    expect(s.star, isFalse);
    expect(s.delta, isTrue);
  });
  test('e-stop memutus semua motor', () {
    final s = SimState()..project = Project.starDelta;
    s.start();
    s.estop = true;
    s.step(0.1);
    expect(s.line, isFalse);
    expect(s.current, 0);
  });
}
