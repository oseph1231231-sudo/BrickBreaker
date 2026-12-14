import 'dart:ui';

/// Pelota
class Ball {
  Offset pos;
  Offset vel; // píxeles por segundo
  double radius;
  bool launched;

  Ball({
    required this.pos,
    required this.vel,
    this.radius = 8,
    this.launched = false,
  });
}

/// Paleta (solo se mueve en horizontal)
class Paddle {
  double x; // centro horizontal
  double y; // posición vertical fija
  double width;
  double height;

  Paddle({
    required this.x,
    required this.y,
    this.width = 90,
    this.height = 14,
  });

  Rect get rect => Rect.fromCenter(
        center: Offset(x, y),
        width: width,
        height: height,
      );
}

/// Tipos de ladrillo
enum BrickType { normal, granite, explosive }

/// Ladrillo
class Brick {
  Rect rect;
  Color color;
  BrickType type;
  int hits; // golpes que le quedan
  bool alive;

  Brick({
    required this.rect,
    required this.color,
    this.type = BrickType.normal,
    int? hits,
  })  : hits = hits ?? (type == BrickType.granite ? 2 : 1),
        alive = true;
}

/// Partícula de explosión
class Particle {
  Offset pos;
  Offset vel;
  double life; // segundos que le quedan
  final double maxLife;
  final Color color;
  final double size;

  Particle({
    required this.pos,
    required this.vel,
    required this.life,
    required this.color,
    required this.size,
  }) : maxLife = life;
}

/// Onda expansiva (anillo que crece y se desvanece)
class Shockwave {
  final Offset center;
  final double maxRadius;
  final double maxAge;
  double age = 0;

  Shockwave({
    required this.center,
    required this.maxRadius,
    this.maxAge = 0.4,
  });
}

enum PowerType { bigPaddle, smallPaddle, slowBall, extraLife }

/// Cápsula que cae al romper un ladrillo
class PowerUp {
  Offset pos;
  final PowerType type;

  PowerUp({required this.pos, required this.type});
}