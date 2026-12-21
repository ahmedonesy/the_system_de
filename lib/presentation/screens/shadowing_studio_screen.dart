import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/arise_theme.dart';
import '../../core/utils/time_formatter.dart';
import '../../data/ai/ai_pipeline_service.dart';
import '../../data/audio/precision_audio_player.dart';
import '../../data/local/database_service.dart';
import '../../data/local/media_storage_service.dart';
import '../../domain/models/ai_extraction.dart';
import '../../domain/models/elena_message.dart';
import '../../domain/models/media_lesson.dart';
import '../../domain/models/srs_card.dart';
import '../../domain/models/subtitle_cue.dart';
import '../state/app_controller.dart';
import 'elena_screen.dart';

class ShadowingStudioScreen extends StatefulWidget {
  const ShadowingStudioScreen({
    super.key,
    required this.lesson,
  });

  final MediaLesson lesson;

  @override
  State<ShadowingStudioScreen> createState() => _ShadowingStudioScreenState();
}

class _ShadowingStudioScreenState extends State<ShadowingStudioScreen> {
  final ScrollController _cueScrollController = ScrollController();
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _userPlaybackPlayer = AudioPlayer();

  VideoPlayerController? _videoController;
  bool _isMediaReady = false;
  bool _isPlaying = false;
  int _positionMs = 0;
  int _durationMs = 0;
  double _playbackSpeed = 1.0;

  List<SubtitleCue> _cues = [];
  int _activeCueIndex = 0;

  // Subtitle display toggles
  bool _showDe = true;
  bool _showAr = true;
  bool _showEn = false;

  // A-B Loop & Shadowing Countdown
  int? _loopStartMs;
  int? _loopEndMs;
  bool _loopCurrentCue = false;
  int _silenceGapMs = 0; // 0, 1500, 3000, 5000
  int _countdownRemainingMs = 0;
  Timer? _countdownTimer;
  Timer? _abComparisonTimer;
  bool _isComparingSideBySide = false;

  // Recording state
  bool _isRecording = false;
  bool _isPlayingRecording = false;

  // AI extraction state
  bool _isExtracting = false;
  AiCancelToken? _aiCancelToken;

  StreamSubscription<void>? _playerCompleteSub;

  bool get _isAudioLesson =>
      widget.lesson.sourceType == MediaSourceType.audio &&
      widget.lesson.hasMedia;

  @override
  void initState() {
    super.initState();
    _playerCompleteSub = _userPlaybackPlayer.onPlayerComplete.listen((_) {
      if (!mounted) return;
      setState(() {
        _isPlayingRecording = false;
        _isComparingSideBySide = false;
      });
    });
    _initStudio();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _abComparisonTimer?.cancel();
    _aiCancelToken?.cancel();
    _playerCompleteSub?.cancel();
    _videoController?.removeListener(_onMediaTick);
    _videoController?.dispose();
    PrecisionAudioPlayer.instance.stop();
    _userPlaybackPlayer.dispose();
    _recorder.dispose();
    _cueScrollController.dispose();
    super.dispose();
  }

  Future<void> _initStudio() async {
    if (widget.lesson.id != null) {
      final cues =
          await DatabaseService.instance.getCuesForLesson(widget.lesson.id!);
      if (mounted) {
        setState(() => _cues = cues);
      }
    }

    final path = widget.lesson.localMediaPath;
    if (path != null && path.isNotEmpty && await File(path).exists()) {
      final vc = VideoPlayerController.file(File(path));
      try {
        await vc.initialize();
        if (widget.lesson.lastPlayedMs > 0 &&
            widget.lesson.lastPlayedMs < vc.value.duration.inMilliseconds) {
          await vc.seekTo(Duration(milliseconds: widget.lesson.lastPlayedMs));
        }
        vc.addListener(_onMediaTick);
        if (mounted) {
          setState(() {
            _videoController = vc;
            _isMediaReady = true;
            _durationMs = vc.value.duration.inMilliseconds;
            _positionMs = vc.value.position.inMilliseconds;
          });
        }
      } catch (e) {
        await vc.dispose();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Media load error: $e')),
          );
        }
      }
    }
  }

  void _onMediaTick() {
    final vc = _videoController;
    if (vc == null || !vc.value.isInitialized || !mounted) return;

    final posMs = vc.value.position.inMilliseconds;
    final playing = vc.value.isPlaying;

    var newIdx = _activeCueIndex;
    for (var i = 0; i < _cues.length; i++) {
      final c = _cues[i];
      if (posMs >= c.startMs && posMs <= c.endMs) {
        newIdx = i;
        break;
      }
    }

    if (playing && _loopStartMs != null && _loopEndMs != null) {
      if (posMs >= _loopEndMs!) {
        vc.seekTo(Duration(milliseconds: _loopStartMs!));
      }
    } else if (playing &&
        _loopCurrentCue &&
        _cues.isNotEmpty &&
        newIdx < _cues.length) {
      final active = _cues[newIdx];
      if (posMs >= active.endMs) {
        if (_silenceGapMs > 0 && _countdownTimer == null) {
          _triggerShadowingPause(active, loopBack: true);
        } else if (_silenceGapMs == 0) {
          vc.seekTo(Duration(milliseconds: active.startMs));
        }
      }
    } else if (playing &&
        _silenceGapMs > 0 &&
        _cues.isNotEmpty &&
        _activeCueIndex < _cues.length &&
        _countdownTimer == null) {
      final prevCue = _cues[_activeCueIndex];
      if (posMs >= prevCue.endMs && posMs <= prevCue.endMs + 250) {
        _triggerShadowingPause(prevCue, loopBack: false);
      }
    }

    setState(() {
      _positionMs = posMs;
      _isPlaying = playing;
      if (newIdx != _activeCueIndex) {
        _activeCueIndex = newIdx;
        _scrollToCue(newIdx);
      }
    });
  }

  void _triggerShadowingPause(SubtitleCue cue, {required bool loopBack}) {
    _videoController?.pause();
    _countdownTimer?.cancel();
    setState(() {
      _countdownRemainingMs = _silenceGapMs;
    });

    const stepMs = 100;
    _countdownTimer = Timer.periodic(const Duration(milliseconds: stepMs), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      final next = _countdownRemainingMs - stepMs;
      if (next <= 0) {
        t.cancel();
        _countdownTimer = null;
        setState(() => _countdownRemainingMs = 0);
        if (loopBack) {
          if (_isAudioLesson) {
            _playExactCueClip(cue);
          } else {
            _videoController?.seekTo(Duration(milliseconds: cue.startMs));
            _videoController?.play();
          }
        } else {
          _videoController?.play();
        }
      } else {
        setState(() => _countdownRemainingMs = next);
      }
    });
  }

  void _scrollToCue(int idx) {
    if (!_cueScrollController.hasClients) return;
    final targetOffset = (idx * 114.0).clamp(
      0.0,
      _cueScrollController.position.maxScrollExtent,
    );
    _cueScrollController.animateTo(
      targetOffset,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  /// Plays an exact ExoPlayer [ClippingAudioSource] slice for audio lessons.
  Future<void> _playExactCueClip(SubtitleCue cue) async {
    final path = widget.lesson.localMediaPath;
    if (path == null || path.isEmpty) return;

    await _videoController?.pause();
    await PrecisionAudioPlayer.instance.playSegment(
      audioPath: path,
      startMs: cue.startMs,
      endMs: cue.endMs,
      speed: _playbackSpeed,
      onCompleted: () {
        if (!mounted) return;
        if (_loopCurrentCue) {
          if (_silenceGapMs > 0) {
            _triggerShadowingPause(cue, loopBack: true);
          } else {
            _playExactCueClip(cue);
          }
        }
      },
    );
  }

  Future<void> _seekToCue(int idx) async {
    if (idx < 0 || idx >= _cues.length) return;
    _countdownTimer?.cancel();
    _countdownTimer = null;
    setState(() {
      _activeCueIndex = idx;
      _countdownRemainingMs = 0;
    });
    final cue = _cues[idx];
    if (_isAudioLesson) {
      await _playExactCueClip(cue);
    } else if (_isMediaReady && _videoController != null) {
      await _videoController!.seekTo(Duration(milliseconds: cue.startMs));
      await _videoController!.play();
    }
  }

  Future<void> _nudgeActiveCue({int startDelta = 0, int endDelta = 0}) async {
    if (_cues.isEmpty || _activeCueIndex >= _cues.length) return;
    final cue = _cues[_activeCueIndex];
    final nextStart = (cue.startMs + startDelta).clamp(0, 86400000);
    final nextEnd = (cue.endMs + endDelta).clamp(nextStart + 250, 86400000);

    final updated = cue.copyWith(startMs: nextStart, endMs: nextEnd);
    setState(() => _cues[_activeCueIndex] = updated);
    await DatabaseService.instance.updateCue(updated);

    if (_isAudioLesson) {
      await _playExactCueClip(updated);
    }
  }

  Future<void> _togglePlayPause() async {
    if (!_isMediaReady || _videoController == null) return;
    _countdownTimer?.cancel();
    _countdownTimer = null;
    await PrecisionAudioPlayer.instance.stop();
    if (_videoController!.value.isPlaying) {
      await _videoController!.pause();
      await _persistLastPlayed();
    } else {
      await _videoController!.play();
    }
  }

  Future<void> _persistLastPlayed() async {
    if (widget.lesson.id == null) return;
    await DatabaseService.instance.updateLesson(
      widget.lesson.copyWith(lastPlayedMs: _positionMs),
    );
  }

  Future<void> _setSpeed(double speed) async {
    setState(() => _playbackSpeed = speed);
    if (_isMediaReady && _videoController != null) {
      await _videoController!.setPlaybackSpeed(speed);
    }
  }

  Future<void> _toggleRecording() async {
    if (_cues.isEmpty) return;
    final activeCue = _cues[_activeCueIndex];

    if (_isRecording) {
      final path = await _recorder.stop();
      if (!mounted) return;
      setState(() => _isRecording = false);
      if (path != null && path.isNotEmpty) {
        final updated = activeCue.copyWith(recordingPath: path);
        setState(() {
          _cues[_activeCueIndex] = updated;
        });
        await DatabaseService.instance.updateCue(updated);
        final xp = await AppController.instance.awardShadowingXp(cue: updated);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Shadowing recorded! +$xp XP awarded.')),
        );
      }
      return;
    }

    final micStatus = await Permission.microphone.request();
    if (!micStatus.isGranted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Microphone permission required for shadowing capture.'),
        ),
      );
      return;
    }

    if (_isPlaying) {
      await _videoController?.pause();
    }
    await PrecisionAudioPlayer.instance.stop();

    final recDir = await MediaStorageService.instance.getRecordingsDirectory();
    final fileName =
        'cue_${widget.lesson.id ?? 0}_${activeCue.id ?? _activeCueIndex}_${DateTime.now().millisecondsSinceEpoch}.m4a';
    final outPath = p.join(recDir.path, fileName);

    await _recorder.start(const RecordConfig(), path: outPath);
    if (!mounted) return;
    setState(() => _isRecording = true);
  }

  Future<void> _playUserRecording(SubtitleCue cue) async {
    final path = cue.recordingPath;
    if (path == null || !await File(path).exists()) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Record your voice on this cue first.')),
      );
      return;
    }

    if (_isPlayingRecording) {
      await _userPlaybackPlayer.stop();
      if (!mounted) return;
      setState(() => _isPlayingRecording = false);
      return;
    }

    if (_isPlaying) {
      await _videoController?.pause();
    }
    await PrecisionAudioPlayer.instance.stop();

    await _userPlaybackPlayer.play(DeviceFileSource(path));
    if (!mounted) return;
    setState(() => _isPlayingRecording = true);
  }

  /// Side-by-side comparison: plays native sample-accurate clip then user's recording.
  Future<void> _compareSideBySide(SubtitleCue cue) async {
    final path = cue.recordingPath;
    if (path == null || !await File(path).exists()) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Record your voice on this cue first.')),
      );
      return;
    }

    _abComparisonTimer?.cancel();
    await _userPlaybackPlayer.stop();

    if (_isAudioLesson && widget.lesson.localMediaPath != null) {
      setState(() => _isComparingSideBySide = true);
      await PrecisionAudioPlayer.instance.playSegment(
        audioPath: widget.lesson.localMediaPath!,
        startMs: cue.startMs,
        endMs: cue.endMs,
        speed: _playbackSpeed,
        onCompleted: () async {
          if (!mounted) return;
          await _userPlaybackPlayer.play(DeviceFileSource(path));
          if (mounted) {
            setState(() => _isPlayingRecording = true);
          }
        },
      );
    } else if (_isMediaReady && _videoController != null) {
      setState(() => _isComparingSideBySide = true);
      await _videoController!.seekTo(Duration(milliseconds: cue.startMs));
      await _videoController!.play();
      final waitMs =
          ((cue.endMs - cue.startMs) / _playbackSpeed).round().clamp(500, 15000);
      _abComparisonTimer = Timer(Duration(milliseconds: waitMs), () async {
        if (!mounted) return;
        await _videoController?.pause();
        await _userPlaybackPlayer.play(DeviceFileSource(path));
        if (mounted) {
          setState(() => _isPlayingRecording = true);
        }
      });
    } else {
      await _playUserRecording(cue);
    }
  }

  Future<void> _extractCueWithAi(SubtitleCue cue) async {
    if (_isExtracting) return;
    final controller = AppController.instance;
    final token = AiCancelToken();
    setState(() {
      _isExtracting = true;
      _aiCancelToken = token;
    });

    try {
      final (result, keyVocab) =
          await AiPipelineService.instance.extractLinguisticsDetailed(
        germanText: cue.textDe,
        provider: controller.activeProvider,
        modelsByProvider: controller.providerModels,
        cancelToken: token,
      );

      final updatedCue = cue.copyWith(
        textAr: cue.textAr.isEmpty ? result.translationAr : cue.textAr,
        textEn: cue.textEn.isEmpty ? result.translationEn : cue.textEn,
        cefrLevel: result.cefrLevel,
        isClinical: result.isClinical,
        separableVerbs: result.separableVerbs,
        verbPrepositions: result.verbPrepositions,
        idioms: result.redewendungen,
        synonymFamily: result.synonymClusters,
        notes: result.grammarSummary,
      );

      await DatabaseService.instance.updateCue(updatedCue);
      final nowMs = DateTime.now().millisecondsSinceEpoch;

      // Save main sentence card linked to exact millisecond audio clip
      await DatabaseService.instance.insertSrsCard(
        SrsCard(
          cueId: updatedCue.id,
          frontDe: updatedCue.textDe,
          backTranslation: '${updatedCue.textAr} • ${updatedCue.textEn}',
          cefrLevel: updatedCue.cefrLevel,
          domainTag: result.domainTag,
          isClinical: updatedCue.isClinical,
          separableVerbs: updatedCue.separableVerbs,
          verbPrepositions: updatedCue.verbPrepositions,
          idioms: updatedCue.idioms,
          synonymFamily: updatedCue.synonymFamily,
          notes: updatedCue.notes,
          audioPath: widget.lesson.localMediaPath,
          audioStartMs: updatedCue.startMs,
          audioEndMs: updatedCue.endMs,
          exampleDe: updatedCue.textDe,
          exampleAr: updatedCue.textAr,
          frequencyScore: updatedCue.isClinical ? 1.35 : 1.0,
          nextReviewAtMs: nowMs,
        ),
      );

      // Save every extracted key vocabulary word linked to this exact audio sentence clip!
      for (final v in keyVocab) {
        await DatabaseService.instance.insertSrsCard(
          SrsCard(
            cueId: updatedCue.id,
            frontDe: v.wordDe,
            backTranslation: v.meaningAr,
            cefrLevel: v.cefrLevel,
            domainTag: v.wordType,
            isClinical: updatedCue.isClinical,
            notes: v.notes,
            audioPath: widget.lesson.localMediaPath,
            audioStartMs: updatedCue.startMs,
            audioEndMs: updatedCue.endMs,
            exampleDe: updatedCue.textDe,
            exampleAr: updatedCue.textAr,
            frequencyScore: 1.25,
            nextReviewAtMs: nowMs,
          ),
        );
      }

      if (!mounted) return;
      setState(() {
        final idx = _cues.indexWhere((c) => c.id == cue.id);
        if (idx != -1) _cues[idx] = updatedCue;
      });
      await controller.refreshAll();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Extracted + ${keyVocab.length} vocab cards linked to exact audio clip!',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isExtracting = false;
          _aiCancelToken = null;
        });
      }
    }
  }

  void _openElenaWithCue(SubtitleCue cue) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Elena • Cue Analysis')),
          body: ElenaScreen(
            initialPrompt: cue.textDe,
            initialMode: cue.isClinical
                ? ElenaDrillMode.fspAnamnese
                : ElenaDrillMode.grammarBreakdown,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeCue =
        _cues.isNotEmpty && _activeCueIndex < _cues.length
            ? _cues[_activeCueIndex]
            : null;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          _persistLastPlayed();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.lesson.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            PopupMenuButton<double>(
              tooltip: 'Playback Speed',
              onSelected: _setSpeed,
              itemBuilder: (_) => const [0.6, 0.75, 0.85, 1.0, 1.15, 1.25]
                  .map(
                    (s) => PopupMenuItem<double>(
                      value: s,
                      child: Text('${s}x'),
                    ),
                  )
                  .toList(),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Center(
                  child: Text(
                    '${_playbackSpeed}x',
                    style: const TextStyle(
                      color: AriseTheme.neonCyan,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            _buildPlayerHeader(activeCue),
            _buildControlsBar(activeCue),
            Expanded(
              child: _cues.isEmpty
                  ? const Center(
                      child: Text(
                        'No cues in this lesson yet.',
                        style: TextStyle(color: AriseTheme.textSecondary),
                      ),
                    )
                  : ListView.builder(
                      controller: _cueScrollController,
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                      itemCount: _cues.length,
                      itemBuilder: (context, idx) {
                        final cue = _cues[idx];
                        final isActive = idx == _activeCueIndex;
                        return _CueCard(
                          cue: cue,
                          isActive: isActive,
                          showDe: _showDe,
                          showAr: _showAr,
                          showEn: _showEn,
                          onTap: () => _seekToCue(idx),
                          onExtractAi: () => _extractCueWithAi(cue),
                          onAskElena: () => _openElenaWithCue(cue),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayerHeader(SubtitleCue? activeCue) {
    final vc = _videoController;
    final hasVideoFrame = _isMediaReady &&
        vc != null &&
        widget.lesson.sourceType == MediaSourceType.video &&
        vc.value.size.width > 0;

    return Container(
      color: Colors.black,
      child: Column(
        children: [
          if (hasVideoFrame)
            AspectRatio(
              aspectRatio: vc.value.aspectRatio.clamp(0.8, 2.2),
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  VideoPlayer(vc),
                  if (activeCue != null) _buildSubtitleOverlay(activeCue),
                  if (_countdownRemainingMs > 0) _buildCountdownBanner(),
                ],
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: const BoxDecoration(
                color: AriseTheme.bgSurface,
                border: Border(
                  bottom: BorderSide(color: AriseTheme.borderCyan),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(
                        _isMediaReady ? Icons.graphic_eq : Icons.menu_book,
                        color: AriseTheme.neonCyan,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _isMediaReady
                              ? 'Precision Audio Clipping Mode (ExoPlayer)'
                              : 'Text & Recording Shadowing Mode',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      if (_countdownRemainingMs > 0)
                        Text(
                          'Speak: ${(_countdownRemainingMs / 1000).toStringAsFixed(1)}s',
                          style: const TextStyle(
                            color: AriseTheme.goldRank,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                    ],
                  ),
                  if (activeCue != null) ...[
                    const SizedBox(height: 10),
                    if (_showDe)
                      Text(
                        activeCue.textDe,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    if (_showAr && activeCue.textAr.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        activeCue.textAr,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AriseTheme.neonCyan,
                          fontSize: 13,
                        ),
                      ),
                    ],
                    if (_showEn && activeCue.textEn.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        activeCue.textEn,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AriseTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          if (_isMediaReady && vc != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              child: Row(
                children: [
                  Text(
                    TimeFormatter.formatCompactMs(_positionMs),
                    style: const TextStyle(fontSize: 11),
                  ),
                  Expanded(
                    child: Slider(
                      value: _positionMs.toDouble().clamp(
                            0.0,
                            (_durationMs > 0 ? _durationMs : 1).toDouble(),
                          ),
                      max: (_durationMs > 0 ? _durationMs : 1).toDouble(),
                      onChanged: (val) {
                        vc.seekTo(Duration(milliseconds: val.round()));
                      },
                    ),
                  ),
                  Text(
                    TimeFormatter.formatCompactMs(_durationMs),
                    style: const TextStyle(fontSize: 11),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSubtitleOverlay(SubtitleCue cue) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: Colors.black.withValues(alpha: 0.68),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_showDe)
            Text(
              cue.textDe,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          if (_showAr && cue.textAr.isNotEmpty)
            Text(
              cue.textAr,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AriseTheme.neonCyan,
                fontSize: 12,
              ),
            ),
          if (_showEn && cue.textEn.isNotEmpty)
            Text(
              cue.textEn,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AriseTheme.textSecondary,
                fontSize: 11,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCountdownBanner() {
    return Positioned(
      top: 12,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: AriseTheme.goldRank.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          'SHADOW NOW • ${(_countdownRemainingMs / 1000).toStringAsFixed(1)}s',
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w900,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildControlsBar(SubtitleCue? activeCue) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: const BoxDecoration(
        color: AriseTheme.bgElevated,
        border: Border(bottom: BorderSide(color: AriseTheme.borderCyan)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                tooltip: 'Previous Cue',
                onPressed: _activeCueIndex > 0
                    ? () => _seekToCue(_activeCueIndex - 1)
                    : null,
                icon: const Icon(Icons.skip_previous),
              ),
              IconButton.filled(
                tooltip: _isAudioLesson
                    ? 'Play Exact Clip'
                    : (_isPlaying ? 'Pause' : 'Play'),
                onPressed: _isAudioLesson && activeCue != null
                    ? () => _playExactCueClip(activeCue)
                    : (_isMediaReady ? _togglePlayPause : null),
                icon: Icon(
                  _isAudioLesson
                      ? Icons.play_circle_fill
                      : (_isPlaying ? Icons.pause : Icons.play_arrow),
                ),
              ),
              IconButton(
                tooltip: 'Next Cue',
                onPressed: _activeCueIndex + 1 < _cues.length
                    ? () => _seekToCue(_activeCueIndex + 1)
                    : null,
                icon: const Icon(Icons.skip_next),
              ),
              IconButton.filledTonal(
                tooltip: _isRecording ? 'Stop Recording' : 'Record Shadowing',
                style: IconButton.styleFrom(
                  backgroundColor: _isRecording
                      ? AriseTheme.alertCrimson
                      : AriseTheme.bgSurface,
                ),
                onPressed: _toggleRecording,
                icon: Icon(_isRecording ? Icons.stop : Icons.mic),
              ),
              IconButton(
                tooltip: 'Play My Recording',
                onPressed: activeCue != null
                    ? () => _playUserRecording(activeCue)
                    : null,
                icon: Icon(
                  _isPlayingRecording
                      ? Icons.stop_circle_outlined
                      : Icons.hearing,
                  color: activeCue?.recordingPath != null
                      ? AriseTheme.clinicalEmerald
                      : AriseTheme.textSecondary,
                ),
              ),
              IconButton(
                tooltip: 'Compare Original vs Mine',
                onPressed: activeCue != null
                    ? () => _compareSideBySide(activeCue)
                    : null,
                icon: Icon(
                  Icons.compare_arrows,
                  color: _isComparingSideBySide
                      ? AriseTheme.neonCyan
                      : activeCue?.recordingPath != null
                          ? AriseTheme.neonCyan
                          : AriseTheme.textSecondary,
                ),
              ),
            ],
          ),
          if (activeCue != null)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ActionChip(
                    label: const Text('Start -100ms'),
                    onPressed: () => _nudgeActiveCue(startDelta: -100),
                  ),
                  const SizedBox(width: 4),
                  ActionChip(
                    label: const Text('Start +100ms'),
                    onPressed: () => _nudgeActiveCue(startDelta: 100),
                  ),
                  const SizedBox(width: 8),
                  ActionChip(
                    label: const Text('End -100ms'),
                    onPressed: () => _nudgeActiveCue(endDelta: -100),
                  ),
                  const SizedBox(width: 4),
                  ActionChip(
                    label: const Text('End +100ms'),
                    onPressed: () => _nudgeActiveCue(endDelta: 100),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 4),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  label: const Text('DE'),
                  selected: _showDe,
                  onSelected: (v) => setState(() => _showDe = v),
                ),
                const SizedBox(width: 6),
                FilterChip(
                  label: const Text('AR'),
                  selected: _showAr,
                  onSelected: (v) => setState(() => _showAr = v),
                ),
                const SizedBox(width: 6),
                FilterChip(
                  label: const Text('EN'),
                  selected: _showEn,
                  onSelected: (v) => setState(() => _showEn = v),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Loop Cue'),
                  selected: _loopCurrentCue,
                  onSelected: (v) => setState(() => _loopCurrentCue = v),
                ),
                const SizedBox(width: 6),
                ActionChip(
                  label: Text(
                    _loopStartMs == null
                        ? 'Set A'
                        : _loopEndMs == null
                            ? 'Set B'
                            : 'Clear A-B',
                  ),
                  onPressed: () {
                    setState(() {
                      if (_loopStartMs == null) {
                        _loopStartMs = _positionMs;
                      } else if (_loopEndMs == null) {
                        _loopEndMs = _positionMs > _loopStartMs!
                            ? _positionMs
                            : _loopStartMs! + 3000;
                      } else {
                        _loopStartMs = null;
                        _loopEndMs = null;
                      }
                    });
                  },
                ),
                const SizedBox(width: 6),
                ActionChip(
                  label: Text(
                    _silenceGapMs == 0
                        ? 'Gap: Off'
                        : 'Gap: ${(_silenceGapMs / 1000).toStringAsFixed(1)}s',
                  ),
                  onPressed: () {
                    setState(() {
                      _silenceGapMs = switch (_silenceGapMs) {
                        0 => 1500,
                        1500 => 3000,
                        3000 => 5000,
                        _ => 0,
                      };
                    });
                  },
                ),
              ],
            ),
          ),
          if (_isExtracting)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Analyzing cue & linking vocab audio...',
                    style: TextStyle(fontSize: 11, color: AriseTheme.neonCyan),
                  ),
                  TextButton(
                    onPressed: () => _aiCancelToken?.cancel(),
                    child: const Text('Cancel', style: TextStyle(fontSize: 11)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CueCard extends StatelessWidget {
  const _CueCard({
    required this.cue,
    required this.isActive,
    required this.showDe,
    required this.showAr,
    required this.showEn,
    required this.onTap,
    required this.onExtractAi,
    required this.onAskElena,
  });

  final SubtitleCue cue;
  final bool isActive;
  final bool showDe;
  final bool showAr;
  final bool showEn;
  final VoidCallback onTap;
  final VoidCallback onExtractAi;
  final VoidCallback onAskElena;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: isActive ? AriseTheme.bgElevated : AriseTheme.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isActive ? AriseTheme.neonCyan : AriseTheme.borderCyan,
          width: isActive ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    '${TimeFormatter.formatMs(cue.startMs)} → ${TimeFormatter.formatMs(cue.endMs)}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AriseTheme.textSecondary,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AriseTheme.neonCyan.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      cue.cefrLevel,
                      style: const TextStyle(
                        color: AriseTheme.neonCyan,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (cue.isClinical) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color:
                            AriseTheme.clinicalEmerald.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'FSP',
                        style: TextStyle(
                          color: AriseTheme.clinicalEmerald,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (cue.shadowCount > 0)
                    Text(
                      '×${cue.shadowCount}',
                      style: const TextStyle(
                        color: AriseTheme.clinicalEmerald,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  IconButton(
                    tooltip: 'AI Extract + Link Vocab Audio',
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    onPressed: onExtractAi,
                    icon: const Icon(
                      Icons.auto_awesome,
                      size: 18,
                      color: AriseTheme.arcaneViolet,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Ask Elena',
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.only(left: 4),
                    onPressed: onAskElena,
                    icon: const Icon(
                      Icons.psychology_alt,
                      size: 18,
                      color: AriseTheme.neonCyan,
                    ),
                  ),
                ],
              ),
              if (showDe) ...[
                const SizedBox(height: 6),
                Text(
                  cue.textDe,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ],
              if (showAr && cue.textAr.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  cue.textAr,
                  style: const TextStyle(
                    color: AriseTheme.neonCyan,
                    fontSize: 13,
                  ),
                ),
              ],
              if (showEn && cue.textEn.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  cue.textEn,
                  style: const TextStyle(
                    color: AriseTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
              if (cue.separableVerbs.isNotEmpty ||
                  cue.verbPrepositions.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  [
                    if (cue.separableVerbs.isNotEmpty)
                      'Verbs: ${cue.separableVerbs.join(', ')}',
                    if (cue.verbPrepositions.isNotEmpty)
                      'Rektion: ${cue.verbPrepositions.join(', ')}',
                  ].join(' • '),
                  style: const TextStyle(
                    color: AriseTheme.arcaneViolet,
                    fontSize: 11,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
