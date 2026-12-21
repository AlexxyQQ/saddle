import '../../../../core/services/vehicle/domain/entities/nav_step.dart';
import '../../../../core/services/vehicle/domain/enums/maneuver.dart';

abstract final class MapsNotificationParser {
  static const String mapsPackage = 'com.google.android.apps.maps';

  static final RegExp _distance = RegExp(
    r'(?<![\w.,])(\d+(?:[.,]\d+)?)\s*(km|mi|ft|m)\b',
    caseSensitive: false,
  );
  static final RegExp _minutes = RegExp(
    r'(?:(\d+)\s*h(?:r|our)?s?\s*)?(\d+)\s*min',
    caseSensitive: false,
  );
  static final RegExp _routeLeft = RegExp(
    r'(\d+(?:[.,]\d+)?)\s*(km|m)\b',
    caseSensitive: false,
  );
  static final RegExp _separators = RegExp(
    r'^(?:[\s·•\-–,]|\b(?:in|then)\b)+|[\s·•\-–,]+$',
    caseSensitive: false,
  );
  static final RegExp _explicitStraight = RegExp(
    r'\b(continue|straight|head)\b',
    caseSensitive: false,
  );
  static final RegExp _oddSpaces = RegExp(r'[\u00A0\u2007\u202F]');

  static NavStep? parse({
    required String? title,
    required String? text,
    required String? subText,
    Maneuver? iconManeuver,
  }) {
    final sub = subText?.replaceAll(_oddSpaces, ' ');
    final parts = [
      for (final part in [title, text])
        if (part != null) part.replaceAll(_oddSpaces, ' ').trim(),
    ].where((part) => part.isNotEmpty).toList();
    final eta = sub == null ? null : _minutes.firstMatch(sub);
    final etaSeconds = eta == null
        ? 0
        : ((int.tryParse(eta.group(1) ?? '') ?? 0) * 60 +
                  int.parse(eta.group(2)!)) *
              60;
    final left = sub == null ? null : _routeLeft.firstMatch(sub);
    final distanceLeftM = left == null ? 0 : _toMeters(left);
    final distPart = parts.where(_distance.hasMatch).firstOrNull;
    if (distPart == null) {
      return _departure(
        parts: parts,
        sub: sub,
        icon: iconManeuver,
        etaSeconds: etaSeconds,
        distanceLeftM: distanceLeftM,
      );
    }
    final distMatch = _distance.firstMatch(distPart)!;
    final distRest = distPart
        .replaceRange(distMatch.start, distMatch.end, '')
        .replaceAll(_separators, '');
    final instruction =
        parts.where((part) => part != distPart).firstOrNull ?? distRest;
    if (instruction.isEmpty) {
      return null;
    }
    return NavStep(
      distanceToTurnM: _toMeters(distMatch),
      etaSeconds: etaSeconds,
      distanceLeftM: distanceLeftM,
      maneuver:
          iconManeuver ??
          _maneuver(instruction: instruction, distRest: distRest),
      instruction: instruction,
    );
  }

  static Maneuver _maneuver({
    required String instruction,
    required String distRest,
  }) {
    final maneuver = Maneuver.fromInstruction(instruction: instruction);
    if (maneuver != Maneuver.straight ||
        _explicitStraight.hasMatch(instruction)) {
      return maneuver;
    }
    return Maneuver.fromInstruction(instruction: '$instruction $distRest');
  }

  static NavStep? _departure({
    required List<String> parts,
    required String? sub,
    required Maneuver? icon,
    required int etaSeconds,
    required int distanceLeftM,
  }) {
    final instruction = parts.where(_explicitStraight.hasMatch).firstOrNull;
    if (instruction == null) {
      return null;
    }
    if (icon == null && (sub == null || !_minutes.hasMatch(sub))) {
      return null;
    }
    return NavStep(
      distanceToTurnM: 0,
      etaSeconds: etaSeconds,
      distanceLeftM: distanceLeftM,
      maneuver: Maneuver.straight,
      instruction: instruction,
    );
  }

  static int _toMeters(RegExpMatch match) {
    final value = double.parse(match.group(1)!.replaceAll(',', '.'));
    final factor = switch (match.group(2)!.toLowerCase()) {
      'km' => 1000,
      'mi' => 1609.34,
      'ft' => 0.3048,
      _ => 1,
    };
    return (value * factor).toInt();
  }
}
