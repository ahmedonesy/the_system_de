import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../domain/models/ai_extraction.dart';

class StorageQuotaStatus {
  const StorageQuotaStatus({
    required this.usedBytes,
    required this.quotaBytes,
    required this.fileCount,
  });

  final int usedBytes;
  final int quotaBytes;
  final int fileCount;

  int get remainingBytes => (quotaBytes - usedBytes).clamp(0, quotaBytes);
  double get usageRatio =>
      quotaBytes > 0 ? (usedBytes / quotaBytes).clamp(0.0, 1.0) : 0.0;
}

class MediaStorageService {
  MediaStorageService._();
  static final MediaStorageService instance = MediaStorageService._();

  static const int defaultQuotaBytes = 2 * 1024 * 1024 * 1024; // 2 GB

  Future<Directory> getMediaDirectory() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'arise_media'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<Directory> getRecordingsDirectory() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'arise_recordings'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<StorageQuotaStatus> getQuotaStatus({
    int quotaBytes = defaultQuotaBytes,
  }) async {
    final mediaDir = await getMediaDirectory();
    final recDir = await getRecordingsDirectory();

    var used = 0;
    var files = 0;

    for (final dir in [mediaDir, recDir]) {
      if (await dir.exists()) {
        await for (final entity in dir.list(recursive: true)) {
          if (entity is File) {
            files++;
            used += await entity.length();
          }
        }
      }
    }

    return StorageQuotaStatus(
      usedBytes: used,
      quotaBytes: quotaBytes,
      fileCount: files,
    );
  }

  Future<String> copyLocalFileToMedia(File sourceFile, String fileName) async {
    final quota = await getQuotaStatus();
    final fileSize = await sourceFile.length();
    if (fileSize > quota.remainingBytes) {
      throw Exception(
        'Storage quota exceeded. Free some space in Vault & Sync first.',
      );
    }

    final mediaDir = await getMediaDirectory();
    final safeName =
        '${DateTime.now().millisecondsSinceEpoch}_${_sanitizeFilename(fileName)}';
    final dest = File(p.join(mediaDir.path, safeName));
    await sourceFile.copy(dest.path);
    return dest.path;
  }

  /// Downloads media from [url] with HTTP Range resume, retry backoff, quota check, and cancellation.
  Future<String> downloadWithResume({
    required String url,
    required String targetFilename,
    required void Function(int receivedBytes, int? totalBytes) onProgress,
    AiCancelToken? cancelToken,
    int quotaBytes = defaultQuotaBytes,
    int maxRetries = 3,
  }) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || !uri.hasScheme) {
      throw ArgumentError('Invalid media URL: $url');
    }

    final mediaDir = await getMediaDirectory();
    final safeName = _sanitizeFilename(targetFilename);
    final partFile = File(p.join(mediaDir.path, '$safeName.part'));
    final finalFile = File(p.join(mediaDir.path, safeName));

    if (await finalFile.exists()) {
      return finalFile.path;
    }

    var attempt = 0;
    while (true) {
      if (cancelToken?.isCancelled == true) {
        throw Exception('Download cancelled.');
      }

      final client = http.Client();
      cancelToken?.addListener(client.close);

      try {
        final existingBytes = await partFile.exists() ? await partFile.length() : 0;
        final request = http.Request('GET', uri);
        if (existingBytes > 0) {
          request.headers['Range'] = 'bytes=$existingBytes-';
        }

        final response = await client.send(request);

        if (response.statusCode == 416 && existingBytes > 0) {
          await partFile.rename(finalFile.path);
          return finalFile.path;
        }

        if (response.statusCode < 200 || response.statusCode >= 300) {
          throw HttpException(
            'HTTP ${response.statusCode} while downloading media.',
            uri: uri,
          );
        }

        final isResumed = response.statusCode == 206;
        final baseOffset = isResumed ? existingBytes : 0;
        final contentLength = response.contentLength;
        final totalBytes =
            contentLength != null ? baseOffset + contentLength : null;

        final quota = await getQuotaStatus(quotaBytes: quotaBytes);
        if (totalBytes != null && (totalBytes - baseOffset) > quota.remainingBytes) {
          throw Exception('Download exceeds configured local storage quota.');
        }

        final sink = partFile.openWrite(
          mode: isResumed ? FileMode.append : FileMode.write,
        );

        var received = baseOffset;
        try {
          await for (final chunk in response.stream) {
            if (cancelToken?.isCancelled == true) {
              throw Exception('Download cancelled.');
            }
            received += chunk.length;
            if (received - baseOffset > quota.remainingBytes) {
              throw Exception('Storage quota reached during download.');
            }
            sink.add(chunk);
            onProgress(received, totalBytes);
          }
        } finally {
          await sink.flush();
          await sink.close();
        }

        await partFile.rename(finalFile.path);
        return finalFile.path;
      } catch (e) {
        if (cancelToken?.isCancelled == true) rethrow;
        attempt++;
        if (attempt > maxRetries) rethrow;
        await Future<void>.delayed(Duration(seconds: 1 << attempt));
      } finally {
        client.close();
      }
    }
  }

  Future<void> clearAllMedia() async {
    final mediaDir = await getMediaDirectory();
    if (await mediaDir.exists()) {
      await for (final entity in mediaDir.list()) {
        await entity.delete(recursive: true);
      }
    }
  }

  String _sanitizeFilename(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    return cleaned.isEmpty ? 'lesson_media.mp4' : cleaned;
  }
}
