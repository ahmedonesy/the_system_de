import 'dart:async';
import 'dart:io';

import 'package:just_audio/just_audio.dart';

/// Sample-accurate audio segment player backed by ExoPlayer [ClippingAudioSource].
class PrecisionAudioPlayer {
  PrecisionAudioPlayer._();
  static final PrecisionAudioPlayer instance = PrecisionAudioPlayer._();

  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<PlayerState>? _stateSub;

  bool _isPlayingSegment = false;
  String? _activeSegmentKey;

  bool get isPlayingSegment => _isPlayingSegment;
  String? get activeSegmentKey => _activeSegmentKey;

  Stream<PlayerState> get playerStateStream => _player.playerStateStream;

  Future<void> playSegment({
    required String audioPath,
    required int startMs,
    required int endMs,
    double speed = 1.0,
    String? segmentKey,
    void Function()? onCompleted,
  }) async {
    final file = File(audioPath);
    if (!await file.exists()) {
      throw Exception('Audio file not found locally: $audioPath');
    }

    await stop();

    final safeStart = startMs < 0 ? 0 : startMs;
    final safeEnd = endMs > safeStart ? endMs : safeStart + 2500;

    final source = ClippingAudioSource(
      start: Duration(milliseconds: safeStart),
      end: Duration(milliseconds: safeEnd),
      child: AudioSource.file(file.path),
    );

    _activeSegmentKey = segmentKey ?? '$audioPath:$safeStart:$safeEnd';
    _isPlayingSegment = true;

    await _player.setAudioSource(source);
    await _player.setSpeed(speed.clamp(0.5, 2.0));

    _stateSub?.cancel();
    _stateSub = _player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        _isPlayingSegment = false;
        _activeSegmentKey = null;
        onCompleted?.call();
      }
    });

    await _player.play();
  }

  Future<void> stop() async {
    await _stateSub?.cancel();
    _stateSub = null;
    _isPlayingSegment = false;
    _activeSegmentKey = null;
    if (_player.playing) {
      await _player.stop();
    }
  }

  Future<void> dispose() async {
    await stop();
    await _player.dispose();
  }
}
