import 'dart:math' as math;
import 'dart:ui';

class LaunchSmokeParticle {
  LaunchSmokeParticle({
    required Offset origin,
    required bool burst,
    required math.Random random,
  }) : x = origin.dx + (random.nextDouble() - .5) * (burst ? 110 : 32),
       y = origin.dy + (random.nextDouble() - .5) * (burst ? 90 : 24),
       vx =
           -1.6 -
           random.nextDouble() * (burst ? 7 : 3.2) +
           (burst ? (random.nextDouble() - .25) * 5 : 0),
       vy = -.7 - random.nextDouble() * (burst ? 4.8 : 1.8),
       size = (burst ? 190 : 95) + random.nextDouble() * (burst ? 210 : 80),
       grow = (burst ? 6.5 : 2.2) + random.nextDouble() * 2.5,
       rotation = random.nextDouble() * math.pi * 2,
       spin = (random.nextDouble() - .5) * .035,
       alpha = (burst ? 0.52 : .34) + random.nextDouble() * .22,
       decay = burst ? 0.008 : .02;
  double x, y, vx, size, rotation, alpha;
  final double vy, grow, spin, decay;

  void advance() {
    x += vx;
    y += vy;
    vx *= .985;
    size += grow;
    rotation += spin;
    alpha -= decay;
  }
}
