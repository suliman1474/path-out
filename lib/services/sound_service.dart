import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class SoundService {
  SoundService._();
  static final SoundService instance = SoundService._();

  final List<AudioPlayer> _exitPool = List<AudioPlayer>.generate(6, (_) => AudioPlayer());
  int _exitIndex = 0;
  final AudioPlayer _block = AudioPlayer();
  final AudioPlayer _hint = AudioPlayer();
  final AudioPlayer _win = AudioPlayer();
  final AudioPlayer _fail = AudioPlayer();

  Future<void> exit() {
    final player = _exitPool[_exitIndex];
    _exitIndex = (_exitIndex + 1) % _exitPool.length;
    return _play(player, 'sfx/exit.mp3', restart: false);
  }

  Future<void> block() => _play(_block, 'sfx/block.wav');
  Future<void> hint() => _play(_hint, 'sfx/hint.wav');
  Future<void> win() => _play(_win, 'sfx/win.wav');
  Future<void> fail() => _play(_fail, 'sfx/fail.wav');

  Future<void> _play(AudioPlayer player, String asset, {bool restart = true}) async {
    try {
      if (restart) await player.stop();
      await player.setVolume(0.42);
      await player.play(AssetSource(asset));
    } catch (error) {
      debugPrint('Sound skipped: $error');
    }
  }
}
