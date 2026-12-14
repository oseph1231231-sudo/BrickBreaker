import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class Sfx {
  static final AudioPlayer _music = AudioPlayer();
  static final Map<String, AudioPool> _pools = {};
  static bool enabled = true;
  static bool _ready = false;

  static const _files = ['brick', 'paddle', 'explosion', 'powerup', 'lose'];

  /// Precarga los efectos de sonido
  static Future<void> init() async {
    if (_ready) return;
    _ready = true;
    for (final f in _files) {
      try {
        _pools[f] = await AudioPool.create(
          source: AssetSource('audio/$f.mp3'),
          maxPlayers: 4,
        );
      } catch (e) {
        debugPrint('AUDIO: no se pudo cargar $f -> $e');
      }
    }
  }

  static Future<void> startMusic() async {
    if (!enabled) return;
    try {
      await _music.setReleaseMode(ReleaseMode.loop);
      await _music.setVolume(0.4);
      await _music.play(AssetSource('audio/music.mp3'));
    } catch (e) {
      debugPrint('AUDIO: error en música -> $e');
    }
  }

  static Future<void> stopMusic() async {
    try {
      await _music.stop();
    } catch (e) {
      debugPrint('AUDIO: error al detener -> $e');
    }
  }

  static Future<void> play(String name) async {
    if (!enabled) return;
    try {
      await _pools[name]?.start(volume: 0.8);
    } catch (e) {
      debugPrint('AUDIO: error al reproducir $name -> $e');
    }
  }
}
