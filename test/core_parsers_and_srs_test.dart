import 'package:flutter_test/flutter_test.dart';
import 'package:the_system_de/core/utils/time_formatter.dart';
import 'package:the_system_de/data/parsers/pipe_importer.dart';
import 'package:the_system_de/data/parsers/subtitle_parser.dart';
import 'package:the_system_de/domain/models/player_stats.dart';
import 'package:the_system_de/domain/models/srs_card.dart';
import 'package:the_system_de/domain/services/srs_engine.dart';

void main() {
  test('TimeFormatter parses SRT and VTT timestamps accurately', () {
    expect(TimeFormatter.parseTimestampMs('00:01:23,456'), 83456);
    expect(TimeFormatter.parseTimestampMs('00:01:23.456'), 83456);
    expect(TimeFormatter.parseTimestampMs('02:10.500'), 130500);
    expect(TimeFormatter.formatMs(83456), '01:23.456');
  });

  test('SubtitleParser parses SRT with dual DE || AR || EN lines', () {
    const sampleSrt = '''
1
00:00:01,000 --> 00:00:04,500
Haben Sie Schmerzen? || هل تشعر بألم؟ || Do you have pain?

2
00:00:05,000 --> 00:00:08,200
Seit gestern Abend.
منذ مساء أمس.
''';

    final cues = SubtitleParser.parse(
      content: sampleSrt,
      lessonId: 1,
      defaultCefr: 'C1',
      defaultClinical: true,
    );

    expect(cues.length, 2);
    expect(cues[0].startMs, 1000);
    expect(cues[0].endMs, 4500);
    expect(cues[0].textDe, 'Haben Sie Schmerzen?');
    expect(cues[0].textAr, 'هل تشعر بألم؟');
    expect(cues[0].textEn, 'Do you have pain?');
    expect(cues[1].textDe, 'Seit gestern Abend.');
    expect(cues[1].textAr, 'منذ مساء أمس.');
  });

  test('PipeImporter ingests both timestamped and text-only lines', () {
    const samplePipe = '''
# Comment line
1000 | 4000 | Die Aufnahme erfolgt stationär. | يتم القبول في المستشفى | Inpatient admission takes place. | C1 | FSP Clinical | Nominalstil
Darüber hinaus ist Bewegung wichtig. | علاوة على ذلك الحركة مهمة | Moreover exercise is important. | B2 | Goethe B2
''';

    final result = PipeImporter.parse(
      content: samplePipe,
      lessonId: 7,
      nowMs: 100000,
    );

    expect(result.cues.length, 2);
    expect(result.cards.length, 2);
    expect(result.cues[0].startMs, 1000);
    expect(result.cues[0].isClinical, isTrue);
    expect(result.cues[1].cefrLevel, 'B2');
    expect(result.cues[1].isClinical, isFalse);
  });

  test('SrsEngine re-queues Again cards with higher errorWeight and awards XP', () {
    const card = SrsCard(
      id: 1,
      frontDe: 'aus|schließen',
      backTranslation: 'rule out',
      isClinical: true,
      nextReviewAtMs: 0,
    );

    final again = SrsEngine.reviewCard(
      card: card,
      rating: SrsRating.again,
      nowMs: 10000,
    );
    expect(again.requeueImmediately, isTrue);
    expect(again.updatedCard.errorWeight, greaterThan(1.0));
    expect(again.updatedCard.lapses, 1);

    final stats = SrsEngine.applyXp(
      current: const PlayerStats(),
      xpDelta: 350,
      now: DateTime(2026, 12, 21),
      incrementShadowed: true,
    );
    expect(stats.level, greaterThanOrEqualTo(3));
    expect(stats.rank, isNot('E-Rank'));
    expect(stats.streakDays, 1);
  });
}
