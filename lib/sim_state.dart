enum Project { pump, starDelta, reverser }
extension ProjectLabel on Project {
  String get label => switch (this) {
        Project.pump => 'Stasiun Pompa',
        Project.starDelta => 'Star-Delta PLC',
        Project.reverser => 'Reverser',
      };
}
class SimState {
  Project project = Project.pump;
  bool mccbOn = true;
  bool estop = false;
  bool overloadTrip = false;
  bool autoMode = true;
  bool pump1 = false;
  bool pump2 = false;
  double level = 0.45;
  bool inflow = true;
  bool line = false;
  bool delta = false;
  bool star = false;
  double starTimer = 0;
  static const double starSetpoint = 5;
  int direction = 0;
  double position = 0.5;
  double tick = 0;
  bool get power => mccbOn && !estop && !overloadTrip;
  bool get anyMotor => switch (project) {
        Project.pump => pump1 || pump2,
        Project.starDelta => line,
        Project.reverser => direction != 0,
      };
  double get voltage => mccbOn ? 400 : 0;
  double get current {
    if (!power || !anyMotor) return 0;
    return switch (project) {
      Project.pump => (pump1 ? 8.4 : 0) + (pump2 ? 8.4 : 0),
      Project.starDelta => star ? 21.0 : 12.6,
      Project.reverser => 6.8,
    };
  }
  String get statusText {
    if (!mccbOn) return 'MCCB OFF - panel tanpa tegangan';
    if (estop) return 'E-STOP AKTIF - putar untuk reset';
    if (overloadTrip) return 'OVERLOAD TRIP - tekan RESET';
    return switch (project) {
      Project.pump =>
        'Level ${(level * 100).round()}%  P1:${pump1 ? "ON" : "OFF"}'
            '  P2:${pump2 ? "ON" : "OFF"}  ${autoMode ? "AUTO" : "MANUAL"}',
      Project.starDelta => !line
          ? 'Siap - tekan START'
          : star
              ? 'STAR ${starTimer.toStringAsFixed(1)}s / ${starSetpoint.toStringAsFixed(0)}s'
              : 'DELTA - motor jalan penuh',
      Project.reverser => direction == 1
          ? 'MAJU ${(position * 100).round()}%'
          : direction == -1
              ? 'MUNDUR ${(position * 100).round()}%'
              : 'Berhenti ${(position * 100).round()}%',
    };
  }
  void step(double dt) {
    tick += dt;
    if (!power) {
      pump1 = pump2 = line = delta = star = false;
      direction = 0;
      starTimer = 0;
      return;
    }
    switch (project) {
      case Project.pump:
        if (inflow) level = (level + dt * 0.02).clamp(0, 1);
        if (autoMode) {
          if (level > 0.85) pump2 = true;
          if (level > 0.6) pump1 = true;
          if (level < 0.25) pump1 = pump2 = false;
        }
        final drain = (pump1 ? 0.035 : 0) + (pump2 ? 0.035 : 0);
        level = (level - drain * dt).clamp(0, 1);
      case Project.starDelta:
        if (line && star) {
          starTimer += dt;
          if (starTimer >= starSetpoint) {
            star = false;
            delta = true;
          }
        }
      case Project.reverser:
        position = (position + direction * dt * 0.12).clamp(0, 1);
        if (position <= 0 || position >= 1) direction = 0;
    }
  }
  void start() {
    if (!power) return;
    switch (project) {
      case Project.pump:
        if (!autoMode) pump1 = true;
      case Project.starDelta:
        if (!line) {
          line = true;
          star = true;
          delta = false;
          starTimer = 0;
        }
      case Project.reverser:
        if (position < 1) direction = 1;
    }
  }
  void stop() {
    pump1 = pump2 = line = delta = star = false;
    direction = 0;
    starTimer = 0;
  }
  void reverse() {
    if (power && project == Project.reverser && position > 0) {
      direction = -1;
    }
  }
}
