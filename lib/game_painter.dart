import 'package:flutter/material.dart';

import 'game_engine.dart';
import 'models.dart';

class GamePainter extends CustomPainter {
  final GameEngine engine;

  GamePainter(this.engine, {Listenable? repaint}) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    // Fondo
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF0D1117),
    );

    // Paredes (izquierda, derecha y arriba; abajo queda abierto)
    final wallPaint = Paint()
      ..color = Colors.white24
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(0, 0), Offset(size.width, 0), wallPaint);
    canvas.drawLine(const Offset(0, 0), Offset(0, size.height), wallPaint);
    canvas.drawLine(
      Offset(size.width, 0),
      Offset(size.width, size.height),
      wallPaint,
    );

    // Ladrillos
    for (final b in engine.bricks) {
      if (!b.alive) continue;

      final rrect = RRect.fromRectAndRadius(b.rect, const Radius.circular(4));
      canvas.drawRRect(rrect, Paint()..color = b.color);

      // Granito con un golpe recibido: se ve más oscuro y con borde
      if (b.type == BrickType.granite) {
        canvas.drawRRect(
          rrect,
          Paint()
            ..color = Colors.white54
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        if (b.hits == 1) {
          canvas.drawRRect(rrect, Paint()..color = Colors.black38);
        }
      }

      // Explosivo: círculo blanco con centro oscuro
      if (b.type == BrickType.explosive) {
        canvas.drawCircle(b.rect.center, 6, Paint()..color = Colors.white);
        canvas.drawCircle(b.rect.center, 3, Paint()..color = Colors.black87);
      }
    }

    // Ondas expansivas
    for (final w in engine.waves) {
      final t = w.age / w.maxAge; // 0 a 1
      canvas.drawCircle(
        w.center,
        w.maxRadius * t,
        Paint()
          ..color = Colors.orangeAccent.withAlpha((255 * (1 - t)).round())
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4 * (1 - t) + 1,
      );
    }

    // Partículas
    for (final p in engine.particles) {
      final t = (p.life / p.maxLife).clamp(0.0, 1.0);
      canvas.drawCircle(
        p.pos,
        p.size * t,
        Paint()..color = p.color.withAlpha((255 * t).round()),
      );
    }

    // Power-ups que caen
    for (final p in engine.powerUps) {
      final rr = RRect.fromRectAndRadius(
        Rect.fromCenter(center: p.pos, width: 34, height: 18),
        const Radius.circular(9),
      );
      canvas.drawRRect(rr, Paint()..color = _powerColor(p.type));
      final lt = TextPainter(
        text: TextSpan(
          text: _powerLabel(p.type),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      lt.paint(canvas, p.pos - Offset(lt.width / 2, lt.height / 2));
    }

    // Paleta
    canvas.drawRRect(
      RRect.fromRectAndRadius(engine.paddle.rect, const Radius.circular(7)),
      Paint()..color = const Color(0xFF29B6F6),
    );

    // Pelota
    canvas.drawCircle(
      engine.ball.pos,
      engine.ball.radius,
      Paint()..color = Colors.white,
    );

    // Puntuación
    // Puntuación, récord y vidas
    final tp = TextPainter(
      text: TextSpan(
        text: 'Puntos: ${engine.score}',
        style: const TextStyle(color: Colors.white, fontSize: 18),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, const Offset(12, 30));

    final rp = TextPainter(
      text: TextSpan(
        text: 'Récord: ${engine.highScore}',
        style: const TextStyle(color: Colors.amber, fontSize: 13),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    rp.paint(canvas, const Offset(12, 54));

    final lp = TextPainter(
      text: TextSpan(
        text: 'Vidas: ${engine.lives}',
        style: const TextStyle(color: Colors.redAccent, fontSize: 18),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    lp.paint(canvas, Offset(size.width - lp.width - 12, 30));

    final nv = TextPainter(
      text: TextSpan(
        text: 'Nivel ${engine.level}',
        style: const TextStyle(color: Colors.white70, fontSize: 14),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    nv.paint(canvas, Offset((size.width - nv.width) / 2, 34));

    // Mensajes de estado
    String? msg;
    switch (engine.state) {
      case GameState.ready:
        msg = 'Toca para lanzar';
        break;
      case GameState.gameOver:
        msg = 'GAME OVER\nToca para reiniciar';
        break;
      case GameState.won:
        msg = '¡GANASTE!\nToca para reiniciar';
        break;
      case GameState.playing:
        break;
    }
    if (msg != null) {
      final mp = TextPainter(
        text: TextSpan(
          text: msg,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width);
      mp.paint(
        canvas,
        Offset((size.width - mp.width) / 2, size.height / 2 - mp.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => true;
}

Color _powerColor(PowerType t) {
  switch (t) {
    case PowerType.bigPaddle:
      return const Color(0xFF43A047);
    case PowerType.smallPaddle:
      return const Color(0xFFE53935);
    case PowerType.slowBall:
      return const Color(0xFF1E88E5);
    case PowerType.extraLife:
      return const Color(0xFFEC407A);
  }
}

String _powerLabel(PowerType t) {
  switch (t) {
    case PowerType.bigPaddle:
      return 'P+';
    case PowerType.smallPaddle:
      return 'P-';
    case PowerType.slowBall:
      return 'S';
    case PowerType.extraLife:
      return '♥';
  }
}
