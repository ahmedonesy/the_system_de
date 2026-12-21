import '../../core/utils/time_formatter.dart';
import '../../domain/models/subtitle_cue.dart';

class SubtitleParser {
  SubtitleParser._();

  static final RegExp _htmlTagRegex = RegExp(r'<[^>]*>');
  static final RegExp _timeArrowRegex = RegExp(
    r'^(\d{1,2}:\d{2}(?::\d{2})?(?:[.,]\d{1,3})?)\s*-->\s*(\d{1,2}:\d{2}(?::\d{2})?(?:[.,]\d{1,3})?)',
  );

  /// Parses both `.srt` and `.vtt` subtitle content into millisecond-indexed [SubtitleCue]s.
  static List<SubtitleCue> parse({
    required String content,
    required int lessonId,
    String defaultCefr = 'B2',
    bool defaultClinical = false,
  }) {
    final normalized = content
        .replaceAll('\uFEFF', '')
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n');

    final lines = normalized.split('\n');
    final cues = <SubtitleCue>[];

    var i = 0;
    var index = 1;

    while (i < lines.length) {
      final line = lines[i].trim();

      if (line.isEmpty ||
          line.startsWith('WEBVTT') ||
          line.startsWith('NOTE') ||
          line.startsWith('STYLE') ||
          line.startsWith('REGION')) {
        i++;
        continue;
      }

      // Skip optional numeric cue ID line if followed by timestamp line
      var timeMatch = _timeArrowRegex.firstMatch(line);
      if (timeMatch == null && i + 1 < lines.length) {
        final nextLine = lines[i + 1].trim();
        final nextMatch = _timeArrowRegex.firstMatch(nextLine);
        if (nextMatch != null) {
          i++;
          timeMatch = nextMatch;
        }
      }

      if (timeMatch == null) {
        i++;
        continue;
      }

      final startMs = TimeFormatter.parseTimestampMs(timeMatch.group(1)!) ?? 0;
      final endMs = TimeFormatter.parseTimestampMs(timeMatch.group(2)!) ??
          (startMs + 2500);
      i++;

      final textLines = <String>[];
      while (i < lines.length && lines[i].trim().isNotEmpty) {
        final cleaned =
            lines[i].replaceAll(_htmlTagRegex, '').trim();
        if (cleaned.isNotEmpty) {
          textLines.add(cleaned);
        }
        i++;
      }

      if (textLines.isEmpty) {
        continue;
      }

      var textDe = textLines.join(' ');
      var textAr = '';
      var textEn = '';

      // Support dual subtitles encoded with `||` separator (e.g. "DE || AR || EN")
      if (textDe.contains('||')) {
        final parts = textDe.split('||').map((e) => e.trim()).toList();
        textDe = parts.isNotEmpty ? parts[0] : textDe;
        if (parts.length > 1) textAr = parts[1];
        if (parts.length > 2) textEn = parts[2];
      } else if (textLines.length == 2 && _containsArabic(textLines[1])) {
        textDe = textLines[0];
        textAr = textLines[1];
      }

      cues.add(
        SubtitleCue(
          lessonId: lessonId,
          cueIndex: index++,
          startMs: startMs,
          endMs: endMs > startMs ? endMs : startMs + 1500,
          textDe: textDe,
          textAr: textAr,
          textEn: textEn,
          cefrLevel: defaultCefr,
          isClinical: defaultClinical,
        ),
      );
    }

    return cues;
  }

  static bool _containsArabic(String value) {
    return RegExp(r'[\u0600-\u06FF]').hasMatch(value);
  }
}
