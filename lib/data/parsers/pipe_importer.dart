import '../../domain/models/srs_card.dart';
import '../../domain/models/subtitle_cue.dart';

class PipeImportResult {
  const PipeImportResult({
    required this.cues,
    required this.cards,
    required this.skippedLines,
  });

  final List<SubtitleCue> cues;
  final List<SrsCard> cards;
  final int skippedLines;
}

/// Parses pipe-delimited (`|`) `.txt` batch files.
///
/// Supported formats per non-empty, non-comment (`#`) line:
/// 1) Timestamped 7+ columns:
///    `startMs | endMs | DE | AR | EN | CEFR | TAG | NOTES`
/// 2) Text-only 2–6 columns:
///    `DE | AR | EN | CEFR | TAG | NOTES`
class PipeImporter {
  PipeImporter._();

  static PipeImportResult parse({
    required String content,
    required int lessonId,
    required int nowMs,
  }) {
    final lines = content
        .replaceAll('\uFEFF', '')
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .split('\n');

    final cues = <SubtitleCue>[];
    final cards = <SrsCard>[];
    var skipped = 0;
    var cueIndex = 1;
    var syntheticCursorMs = 0;

    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#') || line.startsWith('//')) {
        continue;
      }
      if (!line.contains('|')) {
        skipped++;
        continue;
      }

      final cols = line.split('|').map((e) => e.trim()).toList();
      if (cols.length < 2) {
        skipped++;
        continue;
      }

      final firstAsInt = int.tryParse(cols[0]);
      final secondAsInt = cols.length > 1 ? int.tryParse(cols[1]) : null;
      final isTimestamped =
          firstAsInt != null && secondAsInt != null && cols.length >= 3;

      int startMs;
      int endMs;
      String textDe;
      String textAr;
      String textEn;
      String cefr;
      String tag;
      String notes;

      if (isTimestamped) {
        startMs = firstAsInt;
        endMs = secondAsInt > startMs ? secondAsInt : startMs + 3500;
        textDe = cols[2];
        textAr = cols.length > 3 ? cols[3] : '';
        textEn = cols.length > 4 ? cols[4] : '';
        cefr = cols.length > 5 && cols[5].isNotEmpty ? cols[5] : 'B2';
        tag = cols.length > 6 && cols[6].isNotEmpty ? cols[6] : 'Goethe B2';
        notes = cols.length > 7 ? cols.sublist(7).join(' | ') : '';
      } else {
        startMs = syntheticCursorMs;
        endMs = syntheticCursorMs + 4000;
        syntheticCursorMs = endMs + 400;
        textDe = cols[0];
        textAr = cols.length > 1 ? cols[1] : '';
        textEn = cols.length > 2 ? cols[2] : '';
        cefr = cols.length > 3 && cols[3].isNotEmpty ? cols[3] : 'B2';
        tag = cols.length > 4 && cols[4].isNotEmpty ? cols[4] : 'Goethe B2';
        notes = cols.length > 5 ? cols.sublist(5).join(' | ') : '';
      }

      if (textDe.isEmpty) {
        skipped++;
        continue;
      }

      final isClinical = tag.toLowerCase().contains('fsp') ||
          tag.toLowerCase().contains('klinik') ||
          tag.toLowerCase().contains('medical') ||
          tag.toLowerCase().contains('arzt');

      cues.add(
        SubtitleCue(
          lessonId: lessonId,
          cueIndex: cueIndex++,
          startMs: startMs,
          endMs: endMs,
          textDe: textDe,
          textAr: textAr,
          textEn: textEn,
          cefrLevel: cefr.toUpperCase(),
          isClinical: isClinical,
          notes: notes,
        ),
      );

      final backCombined = [
        if (textAr.isNotEmpty) textAr,
        if (textEn.isNotEmpty) textEn,
      ].join(' • ');

      cards.add(
        SrsCard(
          frontDe: textDe,
          backTranslation: backCombined.isEmpty ? notes : backCombined,
          cefrLevel: cefr.toUpperCase(),
          domainTag: tag,
          isClinical: isClinical,
          notes: notes,
          frequencyScore: isClinical ? 1.35 : 1.0,
          nextReviewAtMs: nowMs,
        ),
      );
    }

    return PipeImportResult(
      cues: cues,
      cards: cards,
      skippedLines: skipped,
    );
  }
}
