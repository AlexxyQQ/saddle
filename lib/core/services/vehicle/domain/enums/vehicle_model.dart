import '../entities/vehicle_capabilities.dart';
import '../entities/vehicle_specs.dart';
import 'maneuver.dart';
import 'music_layout.dart';
import 'vehicle_family.dart';
import 'vehicle_series.dart';

enum VehicleModel {
  ntorqSmartXonnect(vehicleId: 9, family: VehicleFamily.smartXonnect),
  ntorqU716(vehicleId: 34, family: VehicleFamily.ntorq, txXor: 0xEB),
  ntorqU577Base(vehicleId: 37, family: VehicleFamily.ntorq),
  ntorqU577Premium(
    vehicleId: 38,
    family: VehicleFamily.ntorq,
    txXor: 0xEA,
    rxXor: 0xEA,
  ),
  ntorqU812(vehicleId: 39, family: VehicleFamily.jupiter),
  ntorqN251(vehicleId: 43, family: VehicleFamily.jupiter),
  ntorqU458(vehicleId: 44, family: VehicleFamily.jupiter),
  ntorqU377(vehicleId: 45, family: VehicleFamily.jupiter),
  raider(vehicleId: 29, family: VehicleFamily.n360, mtu: 137),
  apacheRr310(
    vehicleId: 23,
    family: VehicleFamily.apache,
    txXor: 0xEA,
    rxXor: 0xEA,
    mtu: 141,
  ),
  apacheRtr310(
    vehicleId: 33,
    family: VehicleFamily.apache,
    txXor: 0xEA,
    rxXor: 0xEA,
    mtu: 141,
  ),
  apacheU449(
    vehicleId: 31,
    family: VehicleFamily.apache,
    txXor: 0xEB,
    rxXor: 0xEB,
  ),
  apacheU469(
    vehicleId: 32,
    family: VehicleFamily.apache,
    txXor: 0xEB,
    rxXor: 0xEB,
  ),
  apacheU796(
    vehicleId: 35,
    family: VehicleFamily.apache,
    txXor: 0xEA,
    rxXor: 0xEA,
  ),
  apacheU797(
    vehicleId: 36,
    family: VehicleFamily.apache,
    txXor: 0xEA,
    rxXor: 0xEA,
  ),
  apacheN597(vehicleId: 42, family: VehicleFamily.apache, txXor: 0xEA),
  ronin(
    vehicleId: 25,
    family: VehicleFamily.ronin,
    txXor: 0xEB,
    rxXor: 0xEB,
    mtu: null,
  ),
  jupiterU279(vehicleId: 22, family: VehicleFamily.jupiter, theme: 3),
  jupiterU566(vehicleId: 22, family: VehicleFamily.jupiter, theme: 2, mtu: 515),
  jupiterU745(vehicleId: 22, family: VehicleFamily.jupiter, theme: 4),
  zestU714(vehicleId: 40, family: VehicleFamily.jupiter),
  jupiterU408(vehicleId: 22, family: VehicleFamily.smartXonnect),
  jupiterU532(vehicleId: 22, family: VehicleFamily.smartXonnect, theme: 1),
  iqubeU347(vehicleId: 7, family: VehicleFamily.iqube, ev: true),
  iqubeU829(vehicleId: 52, family: VehicleFamily.iqube, ev: true),
  iqubeU546(vehicleId: 17, family: VehicleFamily.iqube, ev: true, mtu: 141),
  iqubeU467(
    vehicleId: 8,
    family: VehicleFamily.iqube,
    txXor: 0xEB,
    ev: true,
    mtu: 141,
  ),
  iqubeU467Plus(
    vehicleId: 10,
    family: VehicleFamily.iqube,
    txXor: 0xEB,
    ev: true,
    mtu: 141,
  );

  const VehicleModel({
    required this.vehicleId,
    required this.family,
    this.txXor,
    this.rxXor,
    this.theme = 0,
    this.ev = false,
    this.mtu = 512,
  });

  static const VehicleModel fallback = VehicleModel.ntorqU812;
  static const int fullToleranceSteps = 1;
  static const int lcdClusterModelCode = 0xE3;

  static const Map<int, int> _newNtorqArrows = {
    0: 0,
    1: 1,
    2: 2,
    3: 10,
    4: 11,
    5: 12,
    6: 19,
    7: 57,
    8: 22,
    15: 7,
    16: 17,
    65: 27,
    66: 28,
    67: 29,
    68: 48,
    69: 31,
    70: 32,
    71: 33,
  };

  static const Map<int, int> _raiderArrows = {
    0: 0,
    1: 1,
    2: 2,
    3: 10,
    4: 11,
    5: 12,
    6: 9,
    7: 57,
    8: 22,
    15: 2,
    16: 12,
    65: 27,
    66: 28,
    67: 29,
    68: 48,
    69: 31,
    70: 32,
    71: 33,
  };

  static const Map<int, int> _apacheHexArrows = {
    0: 0,
    1: 1,
    2: 2,
    3: 10,
    4: 11,
    5: 12,
    6: 9,
    7: 57,
    8: 22,
    15: 7,
    16: 17,
    65: 27,
    66: 28,
    67: 29,
    68: 48,
    69: 31,
    70: 32,
    71: 33,
  };

  static const Map<Maneuver, int> _roninArrows = {
    Maneuver.slightLeft: 15,
    Maneuver.slightRight: 16,
    Maneuver.uTurn: 41,
    Maneuver.forkLeft: 2,
    Maneuver.forkRight: 5,
  };

  static const Map<int, int> _premiumU577Arrows = {
    0: 0,
    1: 1,
    2: 2,
    3: 10,
    4: 11,
    5: 12,
    6: 9,
    7: 57,
    8: 22,
    15: 7,
    16: 17,
    68: 48,
  };

  static const Map<int, int> _baseU577Arrows = {
    0: 6,
    1: 12,
    2: 10,
    3: 7,
    4: 13,
    5: 11,
    6: 15,
    7: 5,
    8: 2,
    15: 19,
    16: 20,
    68: 45,
  };

  final int vehicleId;
  final VehicleFamily family;
  final int? txXor;
  final int? rxXor;
  final int theme;
  final bool ev;
  final int? mtu;

  VehicleSeries get series => switch (name) {
    final value when value.startsWith('ntorq') => VehicleSeries.ntorq,
    final value when value.startsWith('raider') => VehicleSeries.raider,
    final value when value.startsWith('ronin') => VehicleSeries.ronin,
    final value when value.startsWith('apache') => VehicleSeries.apache,
    final value when value.startsWith('iqube') => VehicleSeries.iqube,
    _ => VehicleSeries.jupiter,
  };

  VehicleSpecs get specs => switch (this) {
    VehicleModel.zestU714 => VehicleSpecs.zest,
    VehicleModel.apacheRr310 ||
    VehicleModel.apacheRtr310 => VehicleSpecs.apache310,
    _ => series.specs,
  };

  bool get isNtorq => series == VehicleSeries.ntorq;

  bool get isApache310 =>
      this == VehicleModel.apacheRr310 || this == VehicleModel.apacheRtr310;

  bool get isOldStackApache =>
      this == VehicleModel.apacheU449 || this == VehicleModel.apacheU469;

  bool get usesNewStack => switch (this) {
    VehicleModel.ntorqU716 ||
    VehicleModel.ntorqU577Base ||
    VehicleModel.ntorqU577Premium ||
    VehicleModel.ntorqU812 ||
    VehicleModel.jupiterU279 ||
    VehicleModel.jupiterU566 ||
    VehicleModel.jupiterU745 ||
    VehicleModel.zestU714 ||
    VehicleModel.apacheRr310 ||
    VehicleModel.apacheRtr310 ||
    VehicleModel.apacheU796 ||
    VehicleModel.apacheU797 ||
    VehicleModel.apacheN597 => true,
    _ => false,
  };

  bool get isJupiterFindMe => switch (this) {
    VehicleModel.jupiterU279 ||
    VehicleModel.jupiterU566 ||
    VehicleModel.jupiterU745 ||
    VehicleModel.zestU714 ||
    VehicleModel.ntorqU812 => true,
    _ => false,
  };

  MusicLayout get musicLayout => switch (this) {
    VehicleModel.jupiterU279 ||
    VehicleModel.jupiterU566 ||
    VehicleModel.jupiterU745 => MusicLayout.standard,
    VehicleModel.ntorqU577Premium ||
    VehicleModel.apacheRr310 ||
    VehicleModel.apacheRtr310 ||
    VehicleModel.apacheN597 => MusicLayout.timed,
    _ => MusicLayout.none,
  };

  int? get throttleDivisor => switch (this) {
    _ when isApache310 => 1,
    _ when family == VehicleFamily.apache && !isOldStackApache => null,
    _ when family == VehicleFamily.iqube => null,
    _ => 2,
  };

  VehicleCapabilities get capabilities => _familyCapabilities.copyWith(
    findMe: isJupiterFindMe,
    musicLayout: musicLayout,
    socialFrame: usesNewStack,
    brightness: usesNewStack,
    ancsControl:
        this == VehicleModel.ntorqU577Base ||
        this == VehicleModel.ntorqU577Premium,
    disconnectFrame:
        isApache310 ||
        family == VehicleFamily.smartXonnect ||
        family == VehicleFamily.n360 ||
        family == VehicleFamily.ronin,
    tyrePressure: isApache310,
    unreadCount:
        family == VehicleFamily.smartXonnect ||
        family == VehicleFamily.n360 ||
        family == VehicleFamily.ronin,
    warningLamps:
        family == VehicleFamily.n360 ||
        family == VehicleFamily.ronin ||
        family == VehicleFamily.apache,
  );

  VehicleCapabilities get _familyCapabilities => switch (family) {
    VehicleFamily.jupiter => VehicleCapabilities(
      music: true,
      weather: true,
      location: true,
      socialCounts: true,
      smsSender: false,
      navigation: family.navLayout,
    ),
    VehicleFamily.ntorq => VehicleCapabilities(
      music: true,
      weather: this == VehicleModel.ntorqU577Premium,
      location: this == VehicleModel.ntorqU577Premium,
      socialCounts: true,
      smsSender: false,
      navigation: family.navLayout,
    ),
    VehicleFamily.smartXonnect => VehicleCapabilities(
      music: false,
      weather: false,
      location: true,
      socialCounts: true,
      smsSender: true,
      birthday: true,
      navigation: family.navLayout,
    ),
    VehicleFamily.n360 => VehicleCapabilities(
      music: true,
      weather: true,
      location: true,
      socialCounts: true,
      smsSender: true,
      gear: true,
      birthday: true,
      navigation: family.navLayout,
    ),
    VehicleFamily.apache => VehicleCapabilities(
      music: false,
      weather: false,
      location: true,
      socialCounts: false,
      smsSender: false,
      gear: true,
      rideMode: true,
      leanAngle: true,
      lapTimer: true,
      birthday: true,
      navigation: family.navLayout,
    ),
    VehicleFamily.ronin => VehicleCapabilities(
      music: false,
      weather: false,
      location: true,
      socialCounts: false,
      smsSender: true,
      gear: true,
      rideMode: true,
      navigation: family.navLayout,
    ),
    VehicleFamily.iqube => VehicleCapabilities(
      music: false,
      weather: false,
      location: false,
      socialCounts: false,
      smsSender: false,
      fuel: false,
      battery: true,
      navigation: family.navLayout,
    ),
  };

  bool get hasTft => capabilities.weather;

  int pictogram({required Maneuver maneuver, int? vehicleModelCode}) {
    int? fromTable(Map<int, int> table) =>
        table[maneuver.mappls] ??
        (maneuver.isRoundabout ? table[Maneuver.roundabout.mappls] : null);
    return switch (this) {
      VehicleModel.raider when vehicleModelCode == lcdClusterModelCode =>
        _raiderArrows[maneuver.mappls] ?? 0,
      VehicleModel.raider ||
      VehicleModel.apacheRr310 ||
      VehicleModel.apacheRtr310 ||
      VehicleModel.ntorqSmartXonnect ||
      VehicleModel.jupiterU408 ||
      VehicleModel.jupiterU532 => maneuver.mappls,
      VehicleModel.apacheU796 ||
      VehicleModel.apacheU797 ||
      VehicleModel.apacheN597 => int.parse(
        '${_apacheHexArrows[maneuver.mappls] ?? 0}',
        radix: 16,
      ),
      VehicleModel.jupiterU279 ||
      VehicleModel.jupiterU745 ||
      VehicleModel.zestU714 ||
      VehicleModel.iqubeU347 ||
      VehicleModel.iqubeU829 ||
      VehicleModel.iqubeU546 ||
      VehicleModel.iqubeU467 ||
      VehicleModel.iqubeU467Plus => maneuver.mappls,
      VehicleModel.jupiterU566 => VehicleModel.ntorqU577Premium.pictogram(
        maneuver: maneuver,
      ),
      VehicleModel.ronin => _roninArrows[maneuver] ?? maneuver.mappls,
      VehicleModel.ntorqU577Base => fromTable(_baseU577Arrows) ?? 5,
      VehicleModel.ntorqU577Premium => int.parse(
        '${fromTable(_premiumU577Arrows) ?? 64}',
        radix: 16,
      ),
      _ when family == VehicleFamily.apache && maneuver == Maneuver.uTurn => 9,
      _ => _newNtorqArrows[maneuver.mappls] ?? 0,
    };
  }

  int get overspeedOff => this == VehicleModel.zestU714 ? 70 : 120;

  bool get fuelPercent =>
      this == VehicleModel.ronin ||
      this == VehicleModel.apacheRr310 ||
      this == VehicleModel.apacheRtr310;

  int get fuelGaugeBars {
    if (this == VehicleModel.raider || this == VehicleModel.ntorqSmartXonnect) {
      return 5;
    }
    if (isNtorq && family == VehicleFamily.jupiter) {
      return 5;
    }
    return family == VehicleFamily.apache ? 8 : 6;
  }

  int? gaugeBars({required int step, int? bars}) {
    if (step < 0) {
      return null;
    }
    final gauge = bars ?? fuelGaugeBars;
    if (step <= gauge) {
      return step;
    }
    return step <= gauge + fullToleranceSteps ? gauge : 0;
  }

  static VehicleModel resolve({
    required VehicleModel? picked,
    required VehicleModel? detected,
  }) {
    if (picked != null && !picked.isNtorq) {
      return picked;
    }
    if (detected?.family == VehicleFamily.smartXonnect) {
      return detected!;
    }
    return picked ?? detected ?? fallback;
  }

  static VehicleModel? detect({required List<int> frame}) {
    if (frame.length < 2) {
      return null;
    }
    final start = frame[0] & 0xFF;
    final did = frame[1] & 0xFF;
    if (start == 0x5A && did == 0x16 || start == 0x5B && did == 0x42) {
      return VehicleModel.ntorqSmartXonnect;
    }
    if (start == 0x5A && (did == 0x6B || did == 0x29)) {
      return VehicleModel.ntorqU577Premium;
    }
    return null;
  }
}
