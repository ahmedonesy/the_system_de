import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../domain/models/elena_message.dart';
import '../../domain/models/media_lesson.dart';
import '../../domain/models/player_stats.dart';
import '../../domain/models/srs_card.dart';
import '../../domain/models/subtitle_cue.dart';
import '../../domain/services/srs_engine.dart';

class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  static const String dbFileName = 'arise_system_de.db';
  static const int _dbVersion = 2;

  Database? _db;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    _db = await _openDatabase();
    return _db!;
  }

  Future<String> getDatabasePath() async {
    final dir = await getDatabasesPath();
    return p.join(dir, dbFileName);
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
  }

  Future<Database> _openDatabase() async {
    final path = await getDatabasePath();
    return openDatabase(
      path,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await _createSchema(db);
        await _seedInitialData(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _safeAddColumn(db, 'srs_cards', 'audio_path TEXT');
          await _safeAddColumn(
            db,
            'srs_cards',
            'audio_start_ms INTEGER NOT NULL DEFAULT 0',
          );
          await _safeAddColumn(
            db,
            'srs_cards',
            'audio_end_ms INTEGER NOT NULL DEFAULT 0',
          );
          await _safeAddColumn(
            db,
            'srs_cards',
            "example_de TEXT NOT NULL DEFAULT ''",
          );
          await _safeAddColumn(
            db,
            'srs_cards',
            "example_ar TEXT NOT NULL DEFAULT ''",
          );
        }
      },
    );
  }

  Future<void> _safeAddColumn(
    Database db,
    String table,
    String columnDef,
  ) async {
    try {
      await db.execute('ALTER TABLE $table ADD COLUMN $columnDef');
    } catch (_) {
      // Column already exists
    }
  }

  Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE lessons (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        source_type TEXT NOT NULL,
        local_media_path TEXT,
        remote_url TEXT,
        duration_ms INTEGER NOT NULL DEFAULT 0,
        domain_tag TEXT NOT NULL DEFAULT 'Goethe B2',
        cefr_level TEXT NOT NULL DEFAULT 'B2',
        created_at_ms INTEGER NOT NULL,
        last_played_ms INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE cues (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        lesson_id INTEGER NOT NULL,
        cue_index INTEGER NOT NULL,
        start_ms INTEGER NOT NULL,
        end_ms INTEGER NOT NULL,
        text_de TEXT NOT NULL,
        text_ar TEXT NOT NULL DEFAULT '',
        text_en TEXT NOT NULL DEFAULT '',
        cefr_level TEXT NOT NULL DEFAULT 'B2',
        is_clinical INTEGER NOT NULL DEFAULT 0,
        separable_verbs_json TEXT NOT NULL DEFAULT '[]',
        verb_prepositions_json TEXT NOT NULL DEFAULT '[]',
        idioms_json TEXT NOT NULL DEFAULT '[]',
        synonym_family_json TEXT NOT NULL DEFAULT '[]',
        notes TEXT NOT NULL DEFAULT '',
        shadow_count INTEGER NOT NULL DEFAULT 0,
        last_shadowed_ms INTEGER NOT NULL DEFAULT 0,
        recording_path TEXT,
        FOREIGN KEY (lesson_id) REFERENCES lessons(id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_cues_lesson_time ON cues (lesson_id, start_ms, end_ms)',
    );

    await db.execute('''
      CREATE TABLE srs_cards (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        cue_id INTEGER,
        front_de TEXT NOT NULL,
        back_translation TEXT NOT NULL,
        cefr_level TEXT NOT NULL DEFAULT 'B2',
        domain_tag TEXT NOT NULL DEFAULT 'Goethe B2',
        is_clinical INTEGER NOT NULL DEFAULT 0,
        separable_verbs_json TEXT NOT NULL DEFAULT '[]',
        verb_prepositions_json TEXT NOT NULL DEFAULT '[]',
        idioms_json TEXT NOT NULL DEFAULT '[]',
        synonym_family_json TEXT NOT NULL DEFAULT '[]',
        notes TEXT NOT NULL DEFAULT '',
        audio_path TEXT,
        audio_start_ms INTEGER NOT NULL DEFAULT 0,
        audio_end_ms INTEGER NOT NULL DEFAULT 0,
        example_de TEXT NOT NULL DEFAULT '',
        example_ar TEXT NOT NULL DEFAULT '',
        ease_factor REAL NOT NULL DEFAULT 2.5,
        interval_days INTEGER NOT NULL DEFAULT 0,
        repetitions INTEGER NOT NULL DEFAULT 0,
        lapses INTEGER NOT NULL DEFAULT 0,
        error_weight REAL NOT NULL DEFAULT 1.0,
        frequency_score REAL NOT NULL DEFAULT 1.0,
        next_review_at_ms INTEGER NOT NULL,
        last_reviewed_at_ms INTEGER NOT NULL DEFAULT 0,
        is_suspended INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (cue_id) REFERENCES cues(id) ON DELETE SET NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_srs_due ON srs_cards (is_suspended, next_review_at_ms, error_weight)',
    );

    await db.execute('''
      CREATE TABLE ai_cache (
        prompt_hash TEXT PRIMARY KEY,
        provider TEXT NOT NULL,
        model TEXT NOT NULL,
        response_json TEXT NOT NULL,
        created_at_ms INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE elena_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        role TEXT NOT NULL,
        content TEXT NOT NULL,
        mode TEXT NOT NULL,
        created_at_ms INTEGER NOT NULL,
        provider_name TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE player_stats (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        xp INTEGER NOT NULL DEFAULT 0,
        streak_days INTEGER NOT NULL DEFAULT 0,
        total_shadowed_cues INTEGER NOT NULL DEFAULT 0,
        total_reviews INTEGER NOT NULL DEFAULT 0,
        daily_xp INTEGER NOT NULL DEFAULT 0,
        daily_goal_xp INTEGER NOT NULL DEFAULT 250,
        last_active_date_iso TEXT NOT NULL DEFAULT ''
      )
    ''');
  }

  Future<void> _seedInitialData(Database db) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await db.insert('player_stats', const PlayerStats().toMap());

    final fspLessonId = await db.insert(
      'lessons',
      MediaLesson(
        title: 'FSP Starter: Anamnese & Aufklärungsgespräch',
        sourceType: MediaSourceType.textOnly,
        domainTag: 'FSP Clinical',
        cefrLevel: 'C1',
        createdAtMs: nowMs,
      ).toMap(),
    );

    final starterCues = [
      SubtitleCue(
        lessonId: fspLessonId,
        cueIndex: 1,
        startMs: 0,
        endMs: 4500,
        textDe:
            'Seit wann leiden Sie unter diesen drückenden Brustschmerzen, und strahlen sie in den linken Arm aus?',
        textAr:
            'منذ متى تعاني من آلام الصدر الضاغطة هذه، وهل تمتد إلى الذراع اليسرى؟',
        textEn:
            'Since when have you been suffering from this pressing chest pain, and does it radiate into your left arm?',
        cefrLevel: 'C1',
        isClinical: true,
        separableVerbs: const ['aus|strahlen'],
        verbPrepositions: const ['leiden unter + Dativ'],
        synonymFamily: const ['strahlen', 'ausstrahlen', 'abstrahlen'],
        notes: 'Classic ACS Anamnese question in FSP.',
      ),
      SubtitleCue(
        lessonId: fspLessonId,
        cueIndex: 2,
        startMs: 5000,
        endMs: 9500,
        textDe:
            'Wir müssen zunächst eine Blutentnahme durchführen, um eine akute Entzündung sicher auszuschließen.',
        textAr:
            'علينا أولاً إجراء سحب دم لنستبعد التهاباً حاداً بشكل مؤكد.',
        textEn:
            'We first need to perform a blood draw in order to reliably rule out acute inflammation.',
        cefrLevel: 'B2',
        isClinical: true,
        separableVerbs: const ['durch|führen', 'aus|schließen'],
        verbPrepositions: const ['um ... zu + Infinitiv'],
        synonymFamily: const ['ausschließen', 'einschließen', 'beschließen'],
        notes: 'Doctor-patient Aufklärung phrasing.',
      ),
      SubtitleCue(
        lessonId: fspLessonId,
        cueIndex: 3,
        startMs: 10000,
        endMs: 14500,
        textDe:
            'Darüber hinaus spielt regelmäßige Bewegung im Alltag eine entscheidende Rolle für die Genesung.',
        textAr:
            'علاوة على ذلك، تلعب الحركة المنتظمة في الحياة اليومية دوراً حاسماً في التعافي.',
        textEn:
            'Furthermore, regular daily physical activity plays a decisive role in recovery.',
        cefrLevel: 'B2',
        isClinical: false,
        idioms: const ['eine entscheidende Rolle spielen'],
        verbPrepositions: const ['eine Rolle spielen für + Akkusativ'],
        synonymFamily: const ['Genesung', 'Erholung', 'Heilung'],
        notes: 'High-value Goethe B2 Schreiben / Sprechen connector.',
      ),
    ];

    for (final cue in starterCues) {
      final cueId = await db.insert('cues', cue.toMap());
      await db.insert(
        'srs_cards',
        SrsCard(
          cueId: cueId,
          frontDe: cue.textDe,
          backTranslation: '${cue.textAr} • ${cue.textEn}',
          cefrLevel: cue.cefrLevel,
          domainTag: cue.isClinical ? 'FSP Clinical' : 'Goethe B2',
          isClinical: cue.isClinical,
          separableVerbs: cue.separableVerbs,
          verbPrepositions: cue.verbPrepositions,
          idioms: cue.idioms,
          synonymFamily: cue.synonymFamily,
          notes: cue.notes,
          exampleDe: cue.textDe,
          exampleAr: cue.textAr,
          audioStartMs: cue.startMs,
          audioEndMs: cue.endMs,
          frequencyScore: cue.isClinical ? 1.4 : 1.15,
          nextReviewAtMs: nowMs,
        ).toMap(),
      );
    }
  }

  // ---- Lessons ----

  Future<List<MediaLesson>> getLessons() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT l.*, COUNT(c.id) AS cue_count
      FROM lessons l
      LEFT JOIN cues c ON c.lesson_id = l.id
      GROUP BY l.id
      ORDER BY l.last_played_ms DESC, l.created_at_ms DESC
    ''');
    return rows.map(MediaLesson.fromMap).toList();
  }

  Future<int> insertLesson(MediaLesson lesson) async {
    final db = await database;
    return db.insert('lessons', lesson.toMap());
  }

  Future<void> updateLesson(MediaLesson lesson) async {
    if (lesson.id == null) return;
    final db = await database;
    await db.update(
      'lessons',
      lesson.toMap(),
      where: 'id = ?',
      whereArgs: [lesson.id],
    );
  }

  Future<void> deleteLesson(int lessonId) async {
    final db = await database;
    await db.delete('lessons', where: 'id = ?', whereArgs: [lessonId]);
  }

  // ---- Cues ----

  Future<List<SubtitleCue>> getCuesForLesson(int lessonId) async {
    final db = await database;
    final rows = await db.query(
      'cues',
      where: 'lesson_id = ?',
      whereArgs: [lessonId],
      orderBy: 'start_ms ASC, cue_index ASC',
    );
    return rows.map(SubtitleCue.fromMap).toList();
  }

  Future<void> insertCuesAndCards({
    required List<SubtitleCue> cues,
    List<SrsCard> cards = const [],
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final insertedCueIds = <int>[];
      for (final cue in cues) {
        final id = await txn.insert('cues', cue.toMap());
        insertedCueIds.add(id);
      }
      for (var i = 0; i < cards.length; i++) {
        final linkedCueId = i < insertedCueIds.length ? insertedCueIds[i] : null;
        final linkedCue = i < cues.length ? cues[i] : null;
        await txn.insert(
          'srs_cards',
          cards[i]
              .copyWith(
                cueId: linkedCueId,
                audioStartMs: cards[i].audioStartMs == 0 && linkedCue != null
                    ? linkedCue.startMs
                    : cards[i].audioStartMs,
                audioEndMs: cards[i].audioEndMs == 0 && linkedCue != null
                    ? linkedCue.endMs
                    : cards[i].audioEndMs,
                exampleDe: cards[i].exampleDe.isEmpty && linkedCue != null
                    ? linkedCue.textDe
                    : cards[i].exampleDe,
                exampleAr: cards[i].exampleAr.isEmpty && linkedCue != null
                    ? linkedCue.textAr
                    : cards[i].exampleAr,
              )
              .toMap(),
        );
      }
    });
  }

  Future<void> updateCue(SubtitleCue cue) async {
    if (cue.id == null) return;
    final db = await database;
    await db.update(
      'cues',
      cue.toMap(),
      where: 'id = ?',
      whereArgs: [cue.id],
    );
    // Keep linked SRS card timings synchronized with fine-tuned cue boundaries
    await db.update(
      'srs_cards',
      {
        'audio_start_ms': cue.startMs,
        'audio_end_ms': cue.endMs,
      },
      where: 'cue_id = ?',
      whereArgs: [cue.id],
    );
  }

  Future<int> linkAudioToLessonCards({
    required int lessonId,
    required String audioPath,
  }) async {
    final db = await database;
    return db.rawUpdate(
      '''
      UPDATE srs_cards
      SET audio_path = ?
      WHERE cue_id IN (SELECT id FROM cues WHERE lesson_id = ?)
      ''',
      [audioPath, lessonId],
    );
  }

  // ---- SRS Cards ----

  Future<List<SrsCard>> getDueCards({int limit = 50}) async {
    final db = await database;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final rows = await db.query(
      'srs_cards',
      where: 'is_suspended = 0 AND next_review_at_ms <= ?',
      whereArgs: [nowMs],
      limit: limit * 2,
    );
    final cards = rows.map(SrsCard.fromMap).toList();
    cards.sort((a, b) => SrsEngine.computePriority(b, nowMs)
        .compareTo(SrsEngine.computePriority(a, nowMs)));
    return cards.take(limit).toList();
  }

  Future<List<SrsCard>> getAllCards({int limit = 250, String query = ''}) async {
    final db = await database;
    final clean = query.trim();
    final rows = clean.isEmpty
        ? await db.query(
            'srs_cards',
            orderBy: 'id DESC',
            limit: limit,
          )
        : await db.query(
            'srs_cards',
            where:
                'front_de LIKE ? OR back_translation LIKE ? OR example_de LIKE ?',
            whereArgs: ['%$clean%', '%$clean%', '%$clean%'],
            orderBy: 'id DESC',
            limit: limit,
          );
    return rows.map(SrsCard.fromMap).toList();
  }

  Future<int> countDueCards() async {
    final db = await database;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM srs_cards WHERE is_suspended = 0 AND next_review_at_ms <= ?',
      [nowMs],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> countTotalCards() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) AS cnt FROM srs_cards');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> insertSrsCard(SrsCard card) async {
    final db = await database;
    return db.insert('srs_cards', card.toMap());
  }

  Future<void> updateSrsCard(SrsCard card) async {
    if (card.id == null) return;
    final db = await database;
    await db.update(
      'srs_cards',
      card.toMap(),
      where: 'id = ?',
      whereArgs: [card.id],
    );
  }

  // ---- AI Cache ----

  Future<String?> getCachedAiResponse(String promptHash) async {
    final db = await database;
    final rows = await db.query(
      'ai_cache',
      where: 'prompt_hash = ?',
      whereArgs: [promptHash],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['response_json'] as String?;
  }

  Future<void> putCachedAiResponse({
    required String promptHash,
    required String provider,
    required String model,
    required String responseJson,
  }) async {
    final db = await database;
    await db.insert(
      'ai_cache',
      {
        'prompt_hash': promptHash,
        'provider': provider,
        'model': model,
        'response_json': responseJson,
        'created_at_ms': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> clearAiCache() async {
    final db = await database;
    await db.delete('ai_cache');
  }

  // ---- Elena Chat History ----

  Future<List<ElenaMessage>> getElenaHistory({int limit = 60}) async {
    final db = await database;
    final rows = await db.query(
      'elena_history',
      orderBy: 'created_at_ms ASC',
      limit: limit,
    );
    return rows.map(ElenaMessage.fromMap).toList();
  }

  Future<int> insertElenaMessage(ElenaMessage msg) async {
    final db = await database;
    return db.insert('elena_history', msg.toMap());
  }

  Future<void> clearElenaHistory() async {
    final db = await database;
    await db.delete('elena_history');
  }

  // ---- Player Stats ----

  Future<PlayerStats> getPlayerStats() async {
    final db = await database;
    final rows = await db.query('player_stats', where: 'id = 1', limit: 1);
    if (rows.isEmpty) {
      const initial = PlayerStats();
      await db.insert('player_stats', initial.toMap());
      return initial;
    }
    return PlayerStats.fromMap(rows.first);
  }

  Future<void> savePlayerStats(PlayerStats stats) async {
    final db = await database;
    await db.insert(
      'player_stats',
      stats.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
