import 'package:flutter/material.dart';

import 'cluster_geometry.dart';

class ClusterCockpitPainter extends CustomPainter {
  const ClusterCockpitPainter({
    required this.cowlLight,
    required this.cowlDark,
    required this.metal,
    required this.glass,
    required this.edge,
    required this.glow,
    required this.fade,
  });

  final Color cowlLight;

  final Color cowlDark;

  final Color metal;

  final Color glass;

  final Color edge;

  final Color glow;

  final Color fade;

  Color steel(double light) => Color.lerp(metal, edge, light)!;

  void surface(Canvas canvas, Path path, List<Color> colors, {double rim = 1}) {
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ).createShader(path.getBounds()),
    );
    if (rim > 0) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = rim
          ..color = fade,
      );
    }
  }

  void stroke(Canvas canvas, Path path, Color color, double width) {
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = width
        ..color = color,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }
    final lcd = ClusterGeometry.of(size: size).lcd;
    final scale = lcd.width / 160;
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(lcd.center.dx, lcd.center.dy)
      ..scale(scale);
    final apron = Path()
      ..moveTo(-96, 34)
      ..quadraticBezierTo(-87, 99, -105, 142)
      ..lineTo(-152, 229)
      ..lineTo(-112, 287)
      ..lineTo(112, 287)
      ..lineTo(152, 229)
      ..lineTo(105, 142)
      ..quadraticBezierTo(87, 99, 96, 34)
      ..close();
    surface(canvas, apron, [steel(.22), metal, fade, steel(.11)]);
    for (final side in [1.0, -1.0]) {
      canvas
        ..save()
        ..scale(side, 1);
      paintControls(canvas);
      surface(
        canvas,
        Path()
          ..moveTo(-101, 67)
          ..lineTo(-65, 92)
          ..lineTo(-78, 159)
          ..lineTo(-135, 240)
          ..lineTo(-145, 225)
          ..lineTo(-99, 132)
          ..close(),
        [cowlLight, cowlDark, fade],
      );
      stroke(
        canvas,
        Path()
          ..moveTo(-83, 107)
          ..lineTo(-90, 148)
          ..lineTo(-124, 202),
        steel(.22),
        1,
      );
      canvas.restore();
    }

    final pocket = Path()
      ..moveTo(-67, 86)
      ..quadraticBezierTo(-30, 103, 4, 98)
      ..lineTo(-4, 147)
      ..lineTo(-66, 164)
      ..quadraticBezierTo(-59, 121, -67, 86)
      ..close();
    surface(canvas, pocket, [steel(.17), metal, fade]);
    stroke(
      canvas,
      Path()
        ..moveTo(-57, 100)
        ..quadraticBezierTo(-37, 108, -12, 107),
      fade,
      4,
    );
    canvas
      ..save()
      ..translate(49, 112)
      ..rotate(.19)
      ..scale(1, .81)
      ..drawCircle(Offset.zero, 13, Paint()..color = fade)
      ..drawCircle(Offset.zero, 10, Paint()..color = steel(.33))
      ..drawCircle(Offset.zero, 7, Paint()..color = metal);
    stroke(
      canvas,
      Path()
        ..moveTo(-3, 3)
        ..lineTo(3, -3),
      steel(.55),
      2,
    );
    canvas.restore();
    final visor = Path()
      ..moveTo(-94, -48)
      ..lineTo(-77, -85)
      ..quadraticBezierTo(-72, -96, -56, -100)
      ..quadraticBezierTo(-5, -112, 54, -102)
      ..quadraticBezierTo(71, -99, 77, -88)
      ..lineTo(94, -48)
      ..close();
    surface(canvas, visor, [steel(.32), metal, fade], rim: 2);
    stroke(
      canvas,
      Path()
        ..moveTo(-70, -91)
        ..quadraticBezierTo(-54, -101, -19, -102),
      steel(.35),
      1,
    );
    final hood = Path()
      ..moveTo(-126, 0)
      ..lineTo(-98, -49)
      ..quadraticBezierTo(-88, -64, -63, -68)
      ..quadraticBezierTo(0, -78, 63, -68)
      ..quadraticBezierTo(88, -64, 98, -49)
      ..lineTo(126, 0)
      ..lineTo(108, 49)
      ..lineTo(49, 81)
      ..quadraticBezierTo(0, 94, -49, 81)
      ..lineTo(-108, 49)
      ..close();
    surface(canvas, hood, [
      steel(.47),
      steel(.13),
      metal,
      fade,
      steel(.17),
    ], rim: 2);
    for (final side in [1.0, -1.0]) {
      canvas
        ..save()
        ..scale(side, 1);
      surface(
        canvas,
        Path()
          ..moveTo(-125, 0)
          ..lineTo(-100, -41)
          ..lineTo(-88, -46)
          ..lineTo(-98, -12)
          ..lineTo(-91, 36)
          ..lineTo(-48, 68)
          ..lineTo(-104, 44)
          ..close(),
        [cowlLight, cowlDark, Color.lerp(cowlDark, fade, .65)!],
      );
      stroke(
        canvas,
        Path()
          ..moveTo(-118, 0)
          ..lineTo(-101, -30),
        Color.lerp(edge, cowlLight, .65)!,
        1.3,
      );
      for (var i = 0; i < 3; i++) {
        stroke(
          canvas,
          Path()
            ..moveTo(-94 + i * 4, 46.0 + i * 4)
            ..lineTo(-71.0 + i * 4, 56 + i * 3),
          fade,
          2,
        );
      }
      canvas.restore();
    }
    final bezel = Path()
      ..moveTo(-90, -29)
      ..quadraticBezierTo(-90, -51, -68, -54)
      ..quadraticBezierTo(0, -63, 68, -54)
      ..quadraticBezierTo(90, -51, 90, -29)
      ..lineTo(86, 30)
      ..quadraticBezierTo(85, 48, 70, 51)
      ..quadraticBezierTo(0, 64, -70, 51)
      ..quadraticBezierTo(-85, 48, -86, 30)
      ..close();
    surface(canvas, bezel, [steel(.38), fade, steel(.17)], rim: 2);
    paintDisplay(canvas, lcd.height / scale);
    canvas.restore();
  }

  void paintControls(Canvas canvas) {
    final stalk = Path()
      ..moveTo(-111, 0)
      ..lineTo(-121, -63)
      ..lineTo(-149, -120);
    stroke(canvas, stalk, fade, 7);
    stroke(canvas, stalk, steel(.35), 3.5);
    final mirror = Path()
      ..moveTo(-146, -112)
      ..quadraticBezierTo(-170, -112, -187, -130)
      ..quadraticBezierTo(-202, -147, -198, -164)
      ..quadraticBezierTo(-164, -175, -127, -150)
      ..lineTo(-119, -139)
      ..quadraticBezierTo(-127, -117, -146, -112)
      ..close();
    surface(canvas, mirror, [steel(.42), metal, fade], rim: 2);
    final lens = Path()
      ..moveTo(-146, -119)
      ..quadraticBezierTo(-183, -123, -194, -157)
      ..quadraticBezierTo(-168, -166, -133, -147)
      ..lineTo(-126, -138)
      ..quadraticBezierTo(-134, -123, -146, -119)
      ..close();
    surface(canvas, lens, [steel(.74), steel(.32), steel(.08), steel(.19)]);
    final lever = Path()
      ..moveTo(-117, -4)
      ..quadraticBezierTo(-140, -18, -152, -7)
      ..quadraticBezierTo(-169, 5, -190, 5);
    stroke(canvas, lever, fade, 5);
    stroke(canvas, lever, steel(.63), 2.6);
    canvas
      ..drawCircle(const Offset(-190, 5), 2.6, Paint()..color = steel(.55))
      ..save()
      ..translate(-117, 9)
      ..rotate(-.23);
    final grip = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-76, -7, 79, 16),
          const Radius.circular(6),
        ),
      );
    surface(canvas, grip, [steel(.33), steel(.09), fade, steel(.22)]);
    for (var i = 0; i < 9; i++) {
      stroke(
        canvas,
        Path()
          ..moveTo(-70 + i * 4.6, -5)
          ..lineTo(-72 + i * 4.6, 6),
        steel(.19),
        1.5,
      );
    }
    surface(
      canvas,
      Path()..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-24, -13, 25, 29),
          const Radius.circular(4),
        ),
      ),
      [steel(.37), metal, fade],
    );
    stroke(
      canvas,
      Path()
        ..moveTo(-19, -5)
        ..lineTo(-12, -5),
      cowlLight,
      2.5,
    );
    canvas.restore();
  }

  void paintDisplay(Canvas canvas, double height) {
    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: 160,
      height: height,
    );
    final screen = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(9)));
    surface(canvas, screen, [
      Color.lerp(glass, glow, .22)!,
      glass,
      fade,
    ], rim: 2);
    final top = rect.top;
    final phosphor = Color.lerp(steel(.52), glow, .22)!;
    final zero = Path()
      ..moveTo(-60, top + 6)
      ..lineTo(-51, top + 6)
      ..lineTo(-54, top + 23)
      ..lineTo(-63, top + 23)
      ..close();
    stroke(canvas, zero, phosphor, 2.4);
    canvas
      ..drawCircle(
        Offset(-46, top + 18),
        2.7,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = phosphor,
      )
      ..drawCircle(
        Offset(-38, top + 18),
        2.7,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = phosphor,
      );
    stroke(
      canvas,
      Path()
        ..moveTo(-46, top + 18)
        ..lineTo(-43, top + 14)
        ..lineTo(-38, top + 18),
      phosphor,
      1,
    );
    for (var i = 0; i < 7; i++) {
      canvas.drawRect(
        Rect.fromLTWH(31 + i * 4.7, top + 20 - i, 3, 4.0 + i),
        Paint()..color = i < 5 ? phosphor : steel(.18),
      );
    }
    stroke(
      canvas,
      Path()
        ..moveTo(-69, top + height * .36)
        ..lineTo(69, top + height * .36),
      steel(.23),
      .7,
    );
  }

  @override
  bool shouldRepaint(ClusterCockpitPainter oldDelegate) =>
      cowlLight != oldDelegate.cowlLight ||
      cowlDark != oldDelegate.cowlDark ||
      metal != oldDelegate.metal ||
      glass != oldDelegate.glass ||
      edge != oldDelegate.edge ||
      glow != oldDelegate.glow ||
      fade != oldDelegate.fade;
}
