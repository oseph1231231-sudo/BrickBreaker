import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'audio.dart';
import 'game_engine.dart';
import 'game_painter.dart';
import 'storage.dart';

class GameScreen extends StatefulWidget {
  final bool randomMode;
  final int difficulty;

  const GameScreen({super.key, this.randomMode = false, this.difficulty = 1});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  GameEngine? engine;
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  final ValueNotifier<int> _frame = ValueNotifier<int>(0);
  int _highScore = 0;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
    HighScoreStorage.load().then((v) {
      _highScore = v;
      engine?.highScore = v;
    });
    Sfx.init().then((_) => Sfx.startMusic());
  }

  void _onTick(Duration elapsed) {
    final e = engine;
    if (e == null) return;
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    e.update(dt);

    // Récord en vivo
    if (e.score > e.highScore) e.highScore = e.score;

    // Guarda el récord una sola vez al terminar la partida
    final ended = e.state == GameState.gameOver || e.state == GameState.won;
    if (ended && !_saved) {
      HighScoreStorage.save(e.highScore);
      _saved = true;
    }
    if (!ended) _saved = false;

    _frame.value++; // fuerza el repintado
  }

  void _onTap() {
    final e = engine;
    if (e == null) return;
    if (e.state == GameState.ready) {
      e.launch();
    } else if (e.state == GameState.gameOver || e.state == GameState.won) {
      e.reset();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    Sfx.stopMusic();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          // Crea el motor la primera vez (o si cambia el tamaño)
          if (engine == null || engine!.size != size) {
            engine = GameEngine(
              size,
              randomMode: widget.randomMode,
              difficulty: widget.difficulty,
            )
              ..highScore = _highScore
              ..onSound = Sfx.play;
          }
          final e = engine!;

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _onTap,
            // Arrastrar: la paleta sigue al dedo
            onPanStart: (d) => e.movePaddle(d.localPosition.dx),
            onPanUpdate: (d) => e.movePaddle(d.localPosition.dx),
            child: CustomPaint(
              size: size,
              painter: GamePainter(e, repaint: _frame),
            ),
          );
        },
      ),
    );
  }
}