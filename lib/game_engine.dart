import 'dart:math';
import 'dart:ui';

import 'models.dart';

enum GameState { ready, playing, gameOver, won }

class GameEngine {
  Size size;
  late Ball ball;
  late Paddle paddle;
  List<Brick> bricks = [];
  int score = 0;
  GameState state = GameState.ready;
  double ballSpeed = 420; // píxeles por segundo
  int lives = 3;
  int highScore = 0;
  int level = 1;
  final List<Particle> particles = [];
  final List<Shockwave> waves = [];
  final Random _rng = Random();
  final List<PowerUp> powerUps = [];
  void Function(String)? onSound;
  double paddleTimer = 0; // segundos restantes del efecto de paleta
  double speedTimer = 0; // segundos restantes de cámara lenta

  // Velocidad real de la pelota (con cámara lenta si está activa)
  double get _speed => speedTimer > 0 ? ballSpeed * 0.6 : ballSpeed;

  static const int totalLevels = 3;

  // Diseño de cada nivel (7 columnas).
  // N = normal, G = granito (2 golpes), E = explosivo, . = vacío
  static const List<List<String>> _levels = [
    ['GGGGGGG', 'NNNNNNN', 'NNNENNN', 'NNNNNNN', 'NNNNNNN', 'NNNNNNN'],
    ['...N...', '..NNN..', '.NNENN.', 'NNGGGNN', '.NNENN.', '..NNN..'],
    ['GNGNGNG', 'NENENEN', 'GNGNGNG', 'NENENEN', '.GGGGG.'],
  ];

  final bool randomMode;
  final int difficulty; // 0 fácil, 1 normal, 2 difícil

  GameEngine(this.size, {this.randomMode = false, this.difficulty = 1}) {
    reset();
  }

  double get _baseSpeed => 380.0 + difficulty * 50;

  /// Reinicia la partida
  void reset() {
    score = 0;
    lives = 4 - difficulty;
    state = GameState.ready;
    paddle = Paddle(x: size.width / 2, y: size.height - 70);
    ball = Ball(pos: Offset(paddle.x, paddle.y - 20), vel: Offset.zero);
    level = 1;
    ballSpeed = _baseSpeed;
    particles.clear();
    waves.clear();
    powerUps.clear();
    paddleTimer = 0;
    speedTimer = 0;
    _buildLevel();
  }

  /// Construye el nivel actual a partir de su diseño
  void _buildLevel() {
    bricks = [];
    const cols = 7;
    const margin = 10.0;
    const gap = 4.0;
    const top = 80.0;
    const brickH = 24.0;

    final pattern = randomMode ? _randomPattern() : _levels[level - 1];
    final brickW = (size.width - margin * 2 - gap * (cols - 1)) / cols;
    const colors = [
      const Color(0xFFE53935),
      const Color(0xFFFB8C00),
      const Color(0xFFFDD835),
      const Color(0xFF43A047),
      const Color(0xFF1E88E5),
      const Color(0xFF8E24AA),
    ];

    for (int r = 0; r < pattern.length; r++) {
      for (int c = 0; c < cols; c++) {
        final ch = pattern[r][c];
        if (ch == '.') continue;

        final type = ch == 'G'
            ? BrickType.granite
            : ch == 'E'
            ? BrickType.explosive
            : BrickType.normal;

        final color = type == BrickType.granite
            ? const Color(0xFF757575)
            : type == BrickType.explosive
            ? const Color(0xFFFF6D00)
            : colors[r % colors.length];

        bricks.add(
          Brick(
            rect: Rect.fromLTWH(
              margin + c * (brickW + gap),
              top + r * (brickH + gap),
              brickW,
              brickH,
            ),
            color: color,
            type: type,
          ),
        );
      }
    }
  }

  /// Genera un diseño aleatorio simétrico según dificultad y nivel
  List<String> _randomPattern() {
    final rows = (4 + difficulty + level ~/ 3).clamp(4, 9).toInt();
    final fill = (0.70 + difficulty * 0.08 + level * 0.01).clamp(0.0, 0.95);
    final graniteP = 0.06 + difficulty * 0.06 + level * 0.01;
    const explosiveP = 0.07;

    String pick() {
      if (_rng.nextDouble() > fill) return '.';
      final y = _rng.nextDouble();
      if (y < graniteP) return 'G';
      if (y < graniteP + explosiveP) return 'E';
      return 'N';
    }

    final pattern = <String>[];
    for (int r = 0; r < rows; r++) {
      final h = List.generate(4, (_) => pick());
      // Se genera la mitad y se refleja para que quede simétrico
      pattern.add([h[0], h[1], h[2], h[3], h[2], h[1], h[0]].join());
    }

    // Garantiza al menos un ladrillo
    if (pattern.every((row) => row.replaceAll('.', '').isEmpty)) {
      pattern[0] = 'NNNNNNN';
    }
    return pattern;
  }

  /// Empieza el nivel actual (la pelota vuelve a la paleta)
  void _startLevel() {
    ballSpeed =
        min(_baseSpeed + (level - 1) * 30, 700.0); // más rápido por nivel
    state = GameState.ready;
    ball.launched = false;
    ball.vel = Offset.zero;
    powerUps.clear();
    paddleTimer = 0;
    speedTimer = 0;
    paddle.width = 90;
    _buildLevel();
  }

  /// Destruye un ladrillo; si es explosivo, destruye los vecinos (en cadena)
  void _destroy(Brick b) {
    if (!b.alive) return;
    b.alive = false;
    score += 10;
    if (_rng.nextDouble() < 0.20) {
      final t = PowerType.values[_rng.nextInt(PowerType.values.length)];
      powerUps.add(PowerUp(pos: b.rect.center, type: t));
    }

    if (b.type == BrickType.explosive) {
      final c = b.rect.center;
      _burst(c, const Color(0xFFFF6D00), 32, 340);
      _burst(c, const Color(0xFFFFEB3B), 16, 220);
      waves.add(Shockwave(center: c, maxRadius: 80));

      final area = b.rect.inflate(6);
      for (final o in bricks) {
        if (o.alive && o.rect.overlaps(area)) _destroy(o);
      }
    } else {
      _burst(b.rect.center, b.color, 8, 170);
    }
  }

  /// Mueve las cápsulas y detecta si la paleta las atrapa
  void _updatePowerUps(double dt) {
    final pr = paddle.rect.inflate(8);
    powerUps.removeWhere((p) {
      p.pos = Offset(p.pos.dx, p.pos.dy + 160 * dt);
      if (pr.contains(p.pos)) {
        _applyPower(p.type);
        return true;
      }
      return p.pos.dy > size.height + 20;
    });
  }

  void _applyPower(PowerType t) {
    onSound?.call('powerup');
    score += 20;
    switch (t) {
      case PowerType.bigPaddle:
        paddle.width = 140;
        paddleTimer = 10;
        break;
      case PowerType.smallPaddle:
        paddle.width = 55;
        paddleTimer = 10;
        break;
      case PowerType.slowBall:
        speedTimer = 8;
        _applySpeed();
        break;
      case PowerType.extraLife:
        if (lives < 5) lives++;
        break;
    }
    movePaddle(paddle.x); // reajusta para no salirse de la pantalla
  }

  /// Ajusta la velocidad actual de la pelota a la velocidad vigente
  void _applySpeed() {
    final d = ball.vel.distance;
    if (d > 0) ball.vel = ball.vel / d * _speed;
  }

  /// Cuenta regresiva de los efectos temporales
  void _updateTimers(double dt) {
    if (paddleTimer > 0) {
      paddleTimer -= dt;
      if (paddleTimer <= 0) {
        paddle.width = 90;
        movePaddle(paddle.x);
      }
    }
    if (speedTimer > 0) {
      speedTimer -= dt;
      if (speedTimer <= 0) _applySpeed();
    }
  }

  /// Lanza partículas en todas direcciones
  void _burst(Offset c, Color color, int n, double speed) {
    for (int i = 0; i < n; i++) {
      final a = _rng.nextDouble() * 2 * pi;
      final s = speed * (0.4 + _rng.nextDouble() * 0.6);
      particles.add(
        Particle(
          pos: c,
          vel: Offset(cos(a), sin(a)) * s,
          life: 0.35 + _rng.nextDouble() * 0.35,
          color: color,
          size: 2 + _rng.nextDouble() * 3,
        ),
      );
    }
  }

  /// Mueve partículas y ondas (corre siempre, aunque la partida no esté jugando)
  void _updateEffects(double dt) {
    dt = dt.clamp(0.0, 0.033);
    for (final p in particles) {
      p.pos += p.vel * dt;
      p.vel = Offset(p.vel.dx, p.vel.dy + 400 * dt); // gravedad
      p.life -= dt;
    }
    particles.removeWhere((p) => p.life <= 0);

    for (final w in waves) {
      w.age += dt;
    }
    waves.removeWhere((w) => w.age >= w.maxAge);
  }

  /// Mueve la paleta (centro en x), sin salirse de la pantalla
  void movePaddle(double x) {
    final half = paddle.width / 2;
    paddle.x = x.clamp(half, size.width - half);
  }

  /// Lanza la pelota en diagonal
  void launch() {
    if (state != GameState.ready) return;
    state = GameState.playing;
    ball.launched = true;
    const angle = pi / 6; // 30° respecto a la vertical
    ball.vel = Offset(sin(angle), -cos(angle)) * _speed;
  }

  /// Actualiza la física (dt en segundos)
  void update(double dt) {
    _updateEffects(dt);
    if (state == GameState.ready) {
      // La pelota sigue a la paleta
      ball.pos = Offset(paddle.x, paddle.y - paddle.height / 2 - ball.radius);
      return;
    }
    if (state != GameState.playing) return;

    dt = dt.clamp(0.0, 0.033); // evita saltos grandes
    ball.pos += ball.vel * dt;

    _wallCollision();
    _paddleCollision();
    _brickCollision();
    _updatePowerUps(dt);
    _updateTimers(dt);

    // Pelota cae por abajo: se pierde
    // Pelota cae por abajo: pierde una vida
    if (ball.pos.dy - ball.radius > size.height) {
      lives--;
      onSound?.call('lose');
      if (lives <= 0) {
        state = GameState.gameOver;
      } else {
        state = GameState.ready;
        ball.launched = false;
        ball.vel = Offset.zero;
      }
    }

    // Sin ladrillos: siguiente nivel o victoria
    if (bricks.every((b) => !b.alive)) {
      if (randomMode || level < totalLevels) {
        level++;
        _startLevel();
      } else {
        state = GameState.won;
      }
    }
  }

  void _wallCollision() {
    final r = ball.radius;
    if (ball.pos.dx - r < 0) {
      ball.pos = Offset(r, ball.pos.dy);
      ball.vel = Offset(ball.vel.dx.abs(), ball.vel.dy);
    } else if (ball.pos.dx + r > size.width) {
      ball.pos = Offset(size.width - r, ball.pos.dy);
      ball.vel = Offset(-ball.vel.dx.abs(), ball.vel.dy);
    }
    if (ball.pos.dy - r < 0) {
      ball.pos = Offset(ball.pos.dx, r);
      ball.vel = Offset(ball.vel.dx, ball.vel.dy.abs());
    }
  }

  void _paddleCollision() {
    if (ball.vel.dy <= 0) return; // solo cuando baja
    final pr = paddle.rect;
    final r = ball.radius;

    final overlapsX = ball.pos.dx >= pr.left - r && ball.pos.dx <= pr.right + r;
    final overlapsY = ball.pos.dy + r >= pr.top && ball.pos.dy < pr.bottom;

    if (overlapsX && overlapsY) {
      // Punto de impacto: -1 (borde izq) a 1 (borde der)
      final hit = ((ball.pos.dx - paddle.x) / (paddle.width / 2)).clamp(
        -1.0,
        1.0,
      );
      final angle = hit * (pi / 3); // hasta 60°
      ball.vel = Offset(sin(angle), -cos(angle)) * _speed;
      ball.pos = Offset(ball.pos.dx, pr.top - r);
      onSound?.call('paddle');
    }
  }

  void _brickCollision() {
    final r = ball.radius;
    for (final b in bricks) {
      if (!b.alive) continue;

      // Punto del ladrillo más cercano al centro de la pelota
      final cx = ball.pos.dx.clamp(b.rect.left, b.rect.right);
      final cy = ball.pos.dy.clamp(b.rect.top, b.rect.bottom);
      final dx = ball.pos.dx - cx;
      final dy = ball.pos.dy - cy;

      if (dx * dx + dy * dy <= r * r) {
        // Rebote según el eje de menor penetración
        if (dx.abs() > dy.abs()) {
          ball.vel = Offset(-ball.vel.dx, ball.vel.dy);
        } else {
          ball.vel = Offset(ball.vel.dx, -ball.vel.dy);
        }

        b.hits--;
        if (b.hits <= 0) {
          onSound?.call(b.type == BrickType.explosive ? 'explosion' : 'brick');
          _destroy(b);
        } else {
          onSound?.call('brick');
          score += 5; // golpe a un ladrillo de granito
        }
        break; // un ladrillo por frame
      }
    }
  }
}
