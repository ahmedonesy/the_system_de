// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_system_de/core/theme/arise_theme.dart';
import 'package:the_system_de/core/utils/time_formatter.dart';
import 'package:the_system_de/data/parsers/pipe_importer.dart';
import 'package:the_system_de/data/parsers/subtitle_parser.dart';
import 'package:the_system_de/data/youtube/youtube_service.dart';
import 'package:the_system_de/domain/models/player_stats.dart';
import 'package:the_system_de/domain/models/srs_card.dart';
import 'package:the_system_de/domain/services/srs_engine.dart';
import 'package:the_system_de/presentation/widgets/living_hero_card.dart';

void main() {
  test('TimeFormatter parses SRT and VTT timestamps accurately', () {
    expect(TimeFormatter.parseTimestampMs('00:01:23,456'), 83456);
    expect(TimeFormatter.parseTimestampMs('00:01:23.456'), 83456);
    expect(TimeFormatter.parseTimestampMs('02:10.500'), 130500);
    expect(TimeFormatter.formatMs(83456), '01:23.456');
  });

  test('YouTubeService parses watch, short, mobile, and shorts URLs', () {
    expect(
      YouTubeService.parseVideoId('https://www.youtube.com/watch?v=PkuuMLiItWQ')
          ?.value,
      'PkuuMLiItWQ',
    );
    expect(
      YouTubeService.parseVideoId('https://youtu.be/PkuuMLiItWQ?t=42')?.value,
      'PkuuMLiItWQ',
    );
    expect(
      YouTubeService.parseVideoId('https://m.youtube.com/watch?v=PkuuMLiItWQ')
          ?.value,
      'PkuuMLiItWQ',
    );
    expect(
      YouTubeService.parseVideoId('https://youtube.com/shorts/PkuuMLiItWQ')
          ?.value,
      'PkuuMLiItWQ',
    );
    expect(YouTubeService.parseVideoId('not-a-valid-id'), isNull);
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

  test('SrsCard preserves linked audio slice and example sentences', () {
    const card = SrsCard(
      id: 42,
      frontDe: 'aus|schließen',
      backTranslation: 'يستبعد',
      audioPath: '/data/arise_media/yt_test.m4a',
      audioStartMs: 5200,
      audioEndMs: 8900,
      exampleDe: 'Wir müssen eine Entzündung ausschließen.',
      exampleAr: 'يجب أن نستبعد التهاباً.',
      nextReviewAtMs: 0,
    );

    expect(card.hasAudioExample, isTrue);
    final roundTrip = SrsCard.fromMap(card.toMap());
    expect(roundTrip.audioPath, '/data/arise_media/yt_test.m4a');
    expect(roundTrip.audioStartMs, 5200);
    expect(roundTrip.audioEndMs, 8900);
    expect(roundTrip.exampleDe, 'Wir müssen eine Entzündung ausschließen.');
    expect(roundTrip.exampleAr, 'يجب أن نستبعد التهاباً.');
  });

  test('SrsEngine re-queues Again cards and advances Hero evolution stages', () {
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

    final eStats = const PlayerStats(xp: 0);
    expect(stageForStats(eStats).rank, 'E-Rank');

    final monarchStats = PlayerStats(xp: PlayerStats.xpRequiredForLevel(50));
    expect(monarchStats.level, 50);
    expect(monarchStats.rank, 'Shadow Monarch');
    expect(stageForStats(monarchStats).rank, 'Shadow Monarch');
  });

  testWidgets('LivingHeroCard renders portrait, rank, and opens Evolution Codex',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AriseTheme.dark(),
        home: const Scaffold(
          body: LivingHeroCard(
            stats: PlayerStats(xp: 500, streakDays: 4),
          ),
        ),
      ),
    );

    expect(find.textContaining('LV.'), findsOneWidget);
    expect(find.textContaining('Tap for Evolution Codex'), findsOneWidget);

    await tester.tap(find.byType(LivingHeroCard));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('HUNTER EVOLUTION CODEX'), findsOneWidget);
  });
}
