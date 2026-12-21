import 'package:flutter/material.dart';

import '../../../../../../core/presentation/design/design.dart';
import '../shared/cowl_red.dart';

class VehicleBodyPainter extends CustomPainter {
  const VehicleBodyPainter({required SaddleColors colors}) : c = colors;
  final SaddleColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final black = c.canvas;
    final silver = c.inkSecondary;
    final graphite = Color.lerp(black, silver, .22)!;
    final metal = [silver, graphite, black];
    final plastic = [graphite, c.surface, black];
    final red = [
      cowlRed(c, 300),
      cowlRed(c, 600),
      cowlRed(c, 900),
      Color.lerp(cowlRed(c, 900), black, .65)!,
    ];
    void panel(Path path, List<Color> colors) {
      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ).createShader(path.getBounds());
      canvas
        ..drawPath(path, paint)
        ..drawPath(
          path,
          paint
            ..shader = null
            ..color = black.withValues(alpha: .82)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.3
            ..strokeJoin = StrokeJoin.round,
        );
    }

    void line(Offset a, Offset b, double width, Color color) {
      canvas.drawLine(
        a,
        b,
        Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = width
          ..color = color,
      );
    }

    final shadow = Paint()
      ..color = black.withValues(alpha: .8)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas
      ..drawOval(const Rect.fromLTWH(65, 408, 144, 7), shadow)
      ..drawOval(const Rect.fromLTWH(422, 392, 144, 7), shadow);
    line(const Offset(453, 232), const Offset(494, 330), 13, black);
    line(const Offset(455, 238), const Offset(483, 307), 8, silver);
    line(const Offset(477, 288), const Offset(494, 330), 11, graphite);
    panel(
      Path()
        ..moveTo(91, 332)
        ..quadraticBezierTo(107, 319, 147, 320)
        ..lineTo(255, 290)
        ..lineTo(247, 326)
        ..lineTo(143, 361)
        ..quadraticBezierTo(84, 370, 91, 332)
        ..close(),
      plastic,
    );
    panel(
      Path()
        ..moveTo(49, 300)
        ..lineTo(145, 297)
        ..lineTo(214, 320)
        ..lineTo(205, 339)
        ..lineTo(73, 328)
        ..close(),
      metal,
    );
    panel(
      Path()
        ..moveTo(61, 302)
        ..lineTo(143, 301)
        ..lineTo(183, 315)
        ..lineTo(80, 319)
        ..close(),
      plastic,
    );
    panel(
      Path()
        ..moveTo(27, 182)
        ..quadraticBezierTo(50, 174, 104, 189)
        ..lineTo(121, 200)
        ..lineTo(51, 190)
        ..close(),
      metal,
    );
    panel(
      Path()
        ..moveTo(57, 187)
        ..quadraticBezierTo(81, 170, 128, 184)
        ..lineTo(174, 195)
        ..quadraticBezierTo(198, 210, 255, 202)
        ..quadraticBezierTo(279, 202, 283, 216)
        ..lineTo(257, 231)
        ..lineTo(99, 216)
        ..close(),
      plastic,
    );
    line(
      const Offset(75, 187),
      const Offset(160, 200),
      1.4,
      silver.withValues(alpha: .48),
    );
    panel(
      Path()
        ..moveTo(30, 194)
        ..lineTo(103, 200)
        ..lineTo(76, 227)
        ..lineTo(43, 216)
        ..close(),
      red,
    );
    panel(
      Path()
        ..moveTo(33, 199)
        ..lineTo(76, 204)
        ..lineTo(53, 212)
        ..close(),
      [c.warning, cowlRed(c, 700)],
    );
    panel(
      Path()
        ..moveTo(48, 211)
        ..lineTo(158, 205)
        ..quadraticBezierTo(220, 223, 279, 214)
        ..lineTo(288, 252)
        ..lineTo(264, 296)
        ..lineTo(177, 300)
        ..lineTo(98, 259)
        ..lineTo(62, 250)
        ..close(),
      red,
    );
    panel(
      Path()
        ..moveTo(61, 218)
        ..lineTo(155, 212)
        ..lineTo(214, 224)
        ..lineTo(147, 228)
        ..lineTo(93, 239)
        ..close(),
      [cowlRed(c, 300), cowlRed(c, 700)],
    );
    panel(
      Path()
        ..moveTo(88, 249)
        ..lineTo(201, 226)
        ..lineTo(173, 245)
        ..lineTo(102, 257)
        ..close(),
      plastic,
    );
    for (var i = 0; i < 3; i++) {
      line(
        Offset(152 + i * 11, 249 - i * 2),
        Offset(171 + i * 11, 244 - i * 2),
        2,
        silver,
      );
    }
    panel(
      Path()
        ..moveTo(260, 221)
        ..lineTo(281, 211)
        ..quadraticBezierTo(302, 215, 293, 249)
        ..lineTo(279, 279)
        ..quadraticBezierTo(306, 290, 365, 276)
        ..lineTo(411, 200)
        ..lineTo(445, 203)
        ..lineTo(395, 302)
        ..lineTo(275, 325)
        ..lineTo(214, 295)
        ..close(),
      plastic,
    );
    panel(
      Path()
        ..moveTo(217, 288)
        ..lineTo(281, 307)
        ..lineTo(384, 286)
        ..lineTo(406, 260)
        ..lineTo(389, 308)
        ..lineTo(273, 330)
        ..lineTo(213, 304)
        ..close(),
      red,
    );
    line(const Offset(283, 298), const Offset(375, 281), 2, graphite);
    panel(
      Path()
        ..moveTo(419, 303)
        ..quadraticBezierTo(436, 252, 481, 251)
        ..quadraticBezierTo(534, 244, 565, 287)
        ..quadraticBezierTo(505, 261, 467, 280)
        ..lineTo(434, 303)
        ..close(),
      red,
    );
    panel(
      Path()
        ..moveTo(383, 274)
        ..quadraticBezierTo(423, 211, 428, 160)
        ..lineTo(417, 125)
        ..lineTo(454, 113)
        ..quadraticBezierTo(494, 147, 514, 212)
        ..lineTo(493, 245)
        ..lineTo(444, 263)
        ..lineTo(397, 291)
        ..close(),
      red,
    );
    panel(
      Path()
        ..moveTo(405, 266)
        ..lineTo(438, 184)
        ..lineTo(452, 163)
        ..lineTo(447, 215)
        ..close(),
      plastic,
    );
    panel(
      Path()
        ..moveTo(455, 134)
        ..quadraticBezierTo(486, 156, 505, 204)
        ..lineTo(487, 190)
        ..lineTo(464, 160)
        ..close(),
      [cowlRed(c, 200), cowlRed(c, 800)],
    );
    panel(
      Path()
        ..moveTo(452, 190)
        ..lineTo(475, 206)
        ..lineTo(506, 203)
        ..lineTo(492, 235)
        ..lineTo(456, 248)
        ..lineTo(436, 244)
        ..close(),
      plastic,
    );
    panel(
      Path()
        ..moveTo(450, 198)
        ..lineTo(476, 213)
        ..lineTo(500, 210)
        ..lineTo(487, 226)
        ..lineTo(472, 229)
        ..close(),
      [c.ink, c.accent, silver],
    );
    line(const Offset(453, 200), const Offset(475, 215), 3, c.ink);
    for (var i = 0; i < 3; i++) {
      line(
        Offset(449 + i * 2, 251 + i * 3),
        Offset(471 + i * 2, 241 + i * 3),
        2,
        graphite,
      );
    }
    line(const Offset(435, 133), const Offset(408, 82), 3, silver);
    line(const Offset(454, 120), const Offset(475, 74), 3, graphite);
    panel(
      Path()
        ..moveTo(405, 86)
        ..quadraticBezierTo(379, 85, 379, 65)
        ..quadraticBezierTo(399, 60, 413, 74)
        ..close(),
      metal,
    );
    panel(
      Path()
        ..moveTo(470, 78)
        ..lineTo(475, 62)
        ..quadraticBezierTo(495, 48, 508, 53)
        ..quadraticBezierTo(506, 72, 470, 78)
        ..close(),
      metal,
    );
    panel(
      Path()
        ..moveTo(415, 124)
        ..lineTo(424, 100)
        ..lineTo(458, 91)
        ..lineTo(473, 121)
        ..lineTo(452, 135)
        ..close(),
      plastic,
    );
    panel(
      Path()
        ..moveTo(411, 127)
        ..lineTo(444, 116)
        ..lineTo(474, 110)
        ..lineTo(487, 130)
        ..lineTo(455, 146)
        ..lineTo(424, 141)
        ..close(),
      red,
    );
    line(const Offset(431, 128), const Offset(397, 126), 8, black);
    line(const Offset(404, 133), const Offset(387, 138), 2, silver);
    canvas.drawCircle(const Offset(494, 330), 4, Paint()..color = silver);
  }

  @override
  bool shouldRepaint(VehicleBodyPainter oldDelegate) => c != oldDelegate.c;
}
