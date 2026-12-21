import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import '../../domain/models/ai_extraction.dart';
import '../../domain/models/subtitle_cue.dart';
import '../local/media_storage_service.dart';
import '../parsers/subtitle_parser.dart';

class YouTubeDownloadResult {
  const YouTubeDownloadResult({
    required this.videoId,
    required this.title,
    required this.audioPath,
    required this.durationMs,
    required this.cues,
    required this.captionLanguage,
  });

  final String videoId;
  final String title;
  final String audioPath;
  final int durationMs;
  final List<SubtitleCue> cues;
  final String captionLanguage;
}

class YouTubeService {
  YouTubeService._();
  static final YouTubeService instance = YouTubeService._();

  static final List<List<YoutubeApiClient>> _clientCascade = [
    [YoutubeApiClient.androidVr],
    [YoutubeApiClient.androidSdkless],
    [YoutubeApiClient.tv],
    [YoutubeApiClient.ios],
    [YoutubeApiClient.mweb],
  ];

  /// Extracts [VideoId] from any youtube.com / youtu.be URL or raw 11-char ID.
  static VideoId? parseVideoId(String urlOrId) {
    final parsed = VideoId.parseVideoId(urlOrId.trim());
    return parsed == null ? null : VideoId(parsed);
  }

  /// Downloads M4A/MP4 audio-only stream (preferred for sample-accurate seeking)
  /// and fetches German timed captions (falling back to [webViewSrtFallback] if provided).
  Future<YouTubeDownloadResult> downloadAudioAndCaptions({
    required String urlOrId,
    required int tempLessonId,
    String? titleOverride,
    String? webViewSrtFallback,
    void Function(String status, double? progress)? onProgress,
    AiCancelToken? cancelToken,
  }) async {
    final videoId = parseVideoId(urlOrId);
    if (videoId == null) {
      throw ArgumentError('Invalid YouTube URL or Video ID.');
    }

    final yt = YoutubeExplode();
    try {
      onProgress?.call('Fetching YouTube video metadata...', null);
      String title = titleOverride?.trim() ?? '';
      int durationMs = 0;
      try {
        final video = await yt.videos.get(videoId);
        if (title.isEmpty) title = video.title;
        durationMs = video.duration?.inMilliseconds ?? 0;
      } catch (_) {
        if (title.isEmpty) title = 'YouTube $videoId';
      }

      if (cancelToken?.isCancelled == true) {
        throw Exception('Download cancelled.');
      }

      // 1. Fetch timed captions (German preferred)
      onProgress?.call('Extracting timed captions...', null);
      final captionResult = await _fetchCaptions(
        yt: yt,
        videoId: videoId,
        lessonId: tempLessonId,
        webViewSrtFallback: webViewSrtFallback,
      );

      if (cancelToken?.isCancelled == true) {
        throw Exception('Download cancelled.');
      }

      // 2. Resolve audio-only stream across client cascade
      onProgress?.call('Resolving best M4A audio stream...', null);
      StreamManifest? manifest;
      Object? lastError;
      for (final clients in _clientCascade) {
        if (cancelToken?.isCancelled == true) {
          throw Exception('Download cancelled.');
        }
        try {
          manifest = await yt.videos.streamsClient.getManifest(
            videoId,
            ytClients: clients,
          );
          if (manifest.audioOnly.isNotEmpty) break;
        } catch (e) {
          lastError = e;
        }
      }

      if (manifest == null || manifest.audioOnly.isEmpty) {
        throw Exception(
          'Could not extract YouTube audio stream ($lastError). Try playing the video in the YouTube tab or attach a local audio file.',
        );
      }

      // Prefer MP4/M4A container so ExoPlayer ClippingAudioSource has exact sample seeking
      final mp4Audios = manifest.audioOnly
          .where((s) => s.container == StreamContainer.mp4)
          .toList();
      final selectedStream = mp4Audios.isNotEmpty
          ? mp4Audios.withHighestBitrate()
          : manifest.audioOnly.withHighestBitrate();

      final totalBytes = selectedStream.size.totalBytes;
      final quota = await MediaStorageService.instance.getQuotaStatus();
      if (totalBytes > quota.remainingBytes) {
        throw Exception('Audio file exceeds local storage quota.');
      }

      final mediaDir = await MediaStorageService.instance.getMediaDirectory();
      final ext = selectedStream.container.name;
      final fileName =
          'yt_${videoId.value}_${DateTime.now().millisecondsSinceEpoch}.$ext';
      final destFile = File(p.join(mediaDir.path, fileName));
      final partFile = File('${destFile.path}.part');

      final sink = partFile.openWrite();
      var received = 0;

      try {
        final byteStream = yt.videos.streamsClient.get(selectedStream);
        await for (final chunk in byteStream) {
          if (cancelToken?.isCancelled == true) {
            throw Exception('Download cancelled.');
          }
          sink.add(chunk);
          received += chunk.length;
          final ratio = totalBytes > 0 ? (received / totalBytes).clamp(0.0, 1.0) : null;
          onProgress?.call(
            'Downloading audio (${(received / (1024 * 1024)).toStringAsFixed(1)} MB)...',
            ratio,
          );
        }
        await sink.flush();
      } finally {
        await sink.close();
      }

      if (cancelToken?.isCancelled == true) {
        if (await partFile.exists()) await partFile.delete();
        throw Exception('Download cancelled.');
      }

      await partFile.rename(destFile.path);

      return YouTubeDownloadResult(
        videoId: videoId.value,
        title: title,
        audioPath: destFile.path,
        durationMs: durationMs,
        cues: captionResult.$1,
        captionLanguage: captionResult.$2,
      );
    } finally {
      yt.close();
    }
  }

  Future<(List<SubtitleCue>, String)> _fetchCaptions({
    required YoutubeExplode yt,
    required VideoId videoId,
    required int lessonId,
    String? webViewSrtFallback,
  }) async {
    try {
      final capManifest = await yt.videos.closedCaptions.getManifest(videoId);
      if (capManifest.tracks.isNotEmpty) {
        final deTracks = capManifest.getByLanguage('de');
        final trackInfo =
            deTracks.isNotEmpty ? deTracks.first : capManifest.tracks.first;
        final track = await yt.videos.closedCaptions.get(trackInfo);
        final rawCaps = track.captions
            .where((c) => c.text.replaceAll(RegExp(r'\s+'), ' ').trim().isNotEmpty)
            .toList();

        final cues = <SubtitleCue>[];
        for (var i = 0; i < rawCaps.length; i++) {
          final cap = rawCaps[i];
          final text = cap.text.replaceAll(RegExp(r'\s+'), ' ').trim();
          final startMs = cap.offset.inMilliseconds;
          var endMs = (cap.offset + cap.duration).inMilliseconds;
          if (i + 1 < rawCaps.length) {
            final nextStart = rawCaps[i + 1].offset.inMilliseconds;
            if (nextStart > startMs && endMs > nextStart) {
              endMs = nextStart;
            }
          }
          if (endMs <= startMs) {
            endMs = startMs + 2000;
          }
          cues.add(
            SubtitleCue(
              lessonId: lessonId,
              cueIndex: i + 1,
              startMs: startMs,
              endMs: endMs,
              textDe: text,
              cefrLevel: 'B2',
            ),
          );
        }

        if (cues.isNotEmpty) {
          return (cues, trackInfo.language.code);
        }
      }
    } catch (_) {
      // Fall back to WebView-intercepted SRT below
    }

    if (webViewSrtFallback != null && webViewSrtFallback.trim().isNotEmpty) {
      final parsed = SubtitleParser.parse(
        content: webViewSrtFallback,
        lessonId: lessonId,
      );
      if (parsed.isNotEmpty) {
        return (parsed, 'de');
      }
    }

    return (const <SubtitleCue>[], 'none');
  }
}
