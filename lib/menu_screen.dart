import 'package:flutter/material.dart';
import 'audio.dart';
import 'game_screen.dart';
import 'storage.dart';
import 'tutorial_screen.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  int _highScore = 0;
  int _difficulty = 1;
  static const _names = ['Fácil', 'Normal', 'Difícil'];

  @override
  void initState() {
    super.initState();
    _load();
    _checkTutorial();
  }

  Future<void> _load() async {
    final v = await HighScoreStorage.load();
    if (mounted) setState(() => _highScore = v);
  }

  /// La primera vez que se abre la app, muestra el tutorial
  Future<void> _checkTutorial() async {
    final seen = await HighScoreStorage.tutorialSeen();
    if (!seen && mounted) {
      await HighScoreStorage.markTutorialSeen();
      if (mounted) _openTutorial();
    }
  }

  void _openTutorial() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TutorialScreen()),
    );
  }

  Future<void> _play({required bool random}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GameScreen(randomMode: random, difficulty: _difficulty),
      ),
    );
    _load(); // al volver, actualiza el récord
  }

  @override
  Widget build(BuildContext context) {
    final btnStyle = ElevatedButton.styleFrom(
      minimumSize: const Size(240, 52),
    );

    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'BRICK\nBREAKER',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF29B6F6),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Récord: $_highScore',
                style: const TextStyle(fontSize: 22, color: Colors.amber),
              ),
              IconButton(
                icon: Icon(
                  Sfx.enabled ? Icons.volume_up : Icons.volume_off,
                  color: Colors.white70,
                ),
                onPressed: () => setState(() => Sfx.enabled = !Sfx.enabled),
              ),
              const Text('Dificultad',
                  style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: List.generate(3, (i) {
                  return ChoiceChip(
                    label: Text(_names[i]),
                    selected: _difficulty == i,
                    onSelected: (_) => setState(() => _difficulty = i),
                  );
                }),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => _play(random: false),
                style: btnStyle,
                child: const Text('JUGAR', style: TextStyle(fontSize: 20)),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => _play(random: true),
                style: btnStyle,
                child: const Text('MODO ALEATORIO',
                    style: TextStyle(fontSize: 20)),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _openTutorial,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(240, 52),
                ),
                child:
                    const Text('CÓMO JUGAR', style: TextStyle(fontSize: 20)),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}