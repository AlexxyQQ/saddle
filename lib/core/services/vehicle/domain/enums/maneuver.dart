enum Maneuver {
  left(mappls: 0, directionText: 'Turn left'),
  sharpLeft(mappls: 1, directionText: 'Sharp left'),
  slightLeft(mappls: 2, directionText: 'Slightly left'),
  right(mappls: 3, directionText: 'Turn right'),
  sharpRight(mappls: 4, directionText: 'Sharp right'),
  slightRight(mappls: 5, directionText: 'Slightly right'),
  uTurn(mappls: 6, directionText: 'U-turn'),
  straight(mappls: 7, directionText: 'Go straight'),
  destination(mappls: 8, directionText: 'Destination'),
  forkLeft(mappls: 15, directionText: 'Keep left'),
  forkRight(mappls: 16, directionText: 'Keep right'),
  roundabout(mappls: 68, directionText: 'Enter roundabout'),
  roundaboutSharpLeft(mappls: 65, directionText: 'Roundabout left'),
  roundaboutLeft(mappls: 66, directionText: 'Roundabout left'),
  roundaboutSlightLeft(mappls: 67, directionText: 'Roundabout left'),
  roundaboutSlightRight(mappls: 69, directionText: 'Roundabout right'),
  roundaboutRight(mappls: 70, directionText: 'Roundabout right'),
  roundaboutSharpRight(mappls: 71, directionText: 'Roundabout right');

  const Maneuver({required this.mappls, required this.directionText});

  final int mappls;
  final String directionText;

  bool get isRoundabout => mappls >= 65 && mappls <= 71;

  bool get towardsLeft => directionText.contains('left');

  bool get towardsRight => directionText.contains('right');

  static Maneuver? tryParse({required String? name}) {
    for (final maneuver in values) {
      if (maneuver.name == name) {
        return maneuver;
      }
    }
    return null;
  }

  static Maneuver fromDrawable({required String name}) {
    final left = name.endsWith('left');
    if (name.contains('roundabout')) {
      return _roundaboutExit(name: name);
    }
    if (name.contains('destination')) {
      return Maneuver.destination;
    }
    if (name.contains('u_turn')) {
      return Maneuver.uTurn;
    }
    if (name.contains('fork') || name.contains('keep')) {
      return left ? Maneuver.forkLeft : Maneuver.forkRight;
    }
    if (name.contains('sharp')) {
      return left ? Maneuver.sharpLeft : Maneuver.sharpRight;
    }
    if (name.contains('slight')) {
      return left ? Maneuver.slightLeft : Maneuver.slightRight;
    }
    if (name.contains('normal')) {
      return left ? Maneuver.left : Maneuver.right;
    }
    return Maneuver.straight;
  }

  static Maneuver _roundaboutExit({required String name}) {
    if (name.contains('u_turn')) {
      return Maneuver.roundaboutSharpRight;
    }
    const exits = {
      'sharp_left': Maneuver.roundaboutSharpLeft,
      'slight_left': Maneuver.roundaboutSlightLeft,
      'normal_left': Maneuver.roundaboutLeft,
      'sharp_right': Maneuver.roundaboutSharpRight,
      'slight_right': Maneuver.roundaboutSlightRight,
      'normal_right': Maneuver.roundaboutRight,
    };
    for (final exit in exits.entries) {
      if (name.contains(exit.key)) {
        return exit.value;
      }
    }
    return Maneuver.roundabout;
  }

  static Maneuver fromInstruction({required String instruction}) {
    final s = instruction.toLowerCase();
    bool has(String part) => s.contains(part);
    final branch = has('fork') || has('ramp') || has('exit') || has('merge');
    if (has('u-turn') || has('u turn') || has('turn around')) {
      return Maneuver.uTurn;
    }
    if (has('roundabout')) {
      return Maneuver.roundabout;
    }
    if (has('arrive') || has('destination')) {
      return Maneuver.destination;
    }
    if (has('sharp left')) {
      return Maneuver.sharpLeft;
    }
    if (has('sharp right')) {
      return Maneuver.sharpRight;
    }
    if (has('bear left') || has('slight left')) {
      return Maneuver.slightLeft;
    }
    if (has('bear right') || has('slight right')) {
      return Maneuver.slightRight;
    }
    if (has('keep left') || branch && has('left')) {
      return Maneuver.forkLeft;
    }
    if (has('keep right') || branch && has('right')) {
      return Maneuver.forkRight;
    }
    if (has('left')) {
      return Maneuver.left;
    }
    if (has('right')) {
      return Maneuver.right;
    }
    return Maneuver.straight;
  }
}
