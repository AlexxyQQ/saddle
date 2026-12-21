import 'dart:math' as math;
import 'dart:ui';

class ClusterGeometry {
  const ClusterGeometry._({required this.size, required this.lcd});

  factory ClusterGeometry.of({required Size size}) {
    final width = math.max(
      0.0,
      math.min(
        size.width * lcdWidthFactor,
        size.height * lcdHeightFactor * lcdAspect,
      ),
    );
    final lcd = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * lcdCenterY),
      width: width,
      height: width / lcdAspect,
    );
    return ClusterGeometry._(size: size, lcd: lcd);
  }

  static const int columns = 4;

  static const int rows = 2;

  static const int cellCount = columns * rows;

  static const double lcdAspect = 1.85;

  static const double lcdWidthFactor = 0.41;

  static const double lcdHeightFactor = 0.30;

  static const double lcdCenterY = 0.55;

  final Size size;

  final Rect lcd;

  Rect get grid => Rect.fromLTRB(
    lcd.left + lcd.width * 0.045,
    lcd.top + lcd.height * 0.36,
    lcd.right - lcd.width * 0.045,
    lcd.bottom - lcd.height * 0.055,
  );

  Rect cell({required int index}) {
    assert(index >= 0 && index < cellCount, 'index out of the 4x2 grid');
    final area = grid;
    final width = area.width / columns;
    final height = area.height / rows;
    return Rect.fromLTWH(
      area.left + (index % columns) * width,
      area.top + (index ~/ columns) * height,
      width,
      height,
    );
  }
}
