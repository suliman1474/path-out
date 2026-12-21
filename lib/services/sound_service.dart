import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class SoundService {
  SoundService._();
  static final SoundService instance = SoundService._();

  final AudioPlayer _exit = AudioPlayer();
  final AudioPlayer _block = AudioPlayer();
  final AudioPlayer _hint = AudioPlayer();
  final AudioPlayer _win = AudioPlayer();
  final AudioPlayer _fail = AudioPlayer();

  Future<void> exit() => _play(_exit, 'sfx/exit.wav');
  Future<void> block() => _play(_block, 'sfx/block.wav');
  Future<void> hint() => _play(_hint, 'sfx/hint.wav');
  Future<void> win() => _play(_win, 'sfx/win.wav');
  Future<void> fail() => _play(_fail, 'sfx/fail.wav');

  Future<void> _play(AudioPlayer player, String asset) async {
    try {
      await player.stop();
      await player.setVolume(0.42);
      await player.play(AssetSource(asset));
    } catch (error) {
      debugPrint('Sound skipped: $error');
    }
  }
}
