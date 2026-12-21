import 'dart:convert';

enum SrsRating {
  again,
  hard,
  good,
  easy,
}

class SrsCard {
  const SrsCard({
    this.id,
    this.cueId,
    required this.frontDe,
    required this.backTranslation,
    this.cefrLevel = 'B2',
    this.domainTag = 'Goethe B2',
    this.isClinical = false,
    this.separableVerbs = const [],
    this.verbPrepositions = const [],
    this.idioms = const [],
    this.synonymFamily = const [],
    this.notes = '',
    this.audioPath,
    this.audioStartMs = 0,
    this.audioEndMs = 0,
    this.exampleDe = '',
    this.exampleAr = '',
    this.easeFactor = 2.5,
    this.intervalDays = 0,
    this.repetitions = 0,
    this.lapses = 0,
    this.errorWeight = 1.0,
    this.frequencyScore = 1.0,
    required this.nextReviewAtMs,
    this.lastReviewedAtMs = 0,
    this.isSuspended = false,
  });

  final int? id;
  final int? cueId;
  final String frontDe;
  final String backTranslation;
  final String cefrLevel;
  final String domainTag;
  final bool isClinical;
  final List<String> separableVerbs;
  final List<String> verbPrepositions;
  final List<String> idioms;
  final List<String> synonymFamily;
  final String notes;
  final String? audioPath;
  final int audioStartMs;
  final int audioEndMs;
  final String exampleDe;
  final String exampleAr;
  final double easeFactor;
  final int intervalDays;
  final int repetitions;
  final int lapses;
  final double errorWeight;
  final double frequencyScore;
  final int nextReviewAtMs;
  final int lastReviewedAtMs;
  final bool isSuspended;

  bool get hasAudioExample =>
      audioPath != null && audioPath!.trim().isNotEmpty && audioEndMs > audioStartMs;

  SrsCard copyWith({
    int? id,
    int? cueId,
    String? frontDe,
    String? backTranslation,
    String? cefrLevel,
    String? domainTag,
    bool? isClinical,
    List<String>? separableVerbs,
    List<String>? verbPrepositions,
    List<String>? idioms,
    List<String>? synonymFamily,
    String? notes,
    String? audioPath,
    int? audioStartMs,
    int? audioEndMs,
    String? exampleDe,
    String? exampleAr,
    double? easeFactor,
    int? intervalDays,
    int? repetitions,
    int? lapses,
    double? errorWeight,
    double? frequencyScore,
    int? nextReviewAtMs,
    int? lastReviewedAtMs,
    bool? isSuspended,
  }) {
    return SrsCard(
      id: id ?? this.id,
      cueId: cueId ?? this.cueId,
      frontDe: frontDe ?? this.frontDe,
      backTranslation: backTranslation ?? this.backTranslation,
      cefrLevel: cefrLevel ?? this.cefrLevel,
      domainTag: domainTag ?? this.domainTag,
      isClinical: isClinical ?? this.isClinical,
      separableVerbs: separableVerbs ?? this.separableVerbs,
      verbPrepositions: verbPrepositions ?? this.verbPrepositions,
      idioms: idioms ?? this.idioms,
      synonymFamily: synonymFamily ?? this.synonymFamily,
      notes: notes ?? this.notes,
      audioPath: audioPath ?? this.audioPath,
      audioStartMs: audioStartMs ?? this.audioStartMs,
      audioEndMs: audioEndMs ?? this.audioEndMs,
      exampleDe: exampleDe ?? this.exampleDe,
      exampleAr: exampleAr ?? this.exampleAr,
      easeFactor: easeFactor ?? this.easeFactor,
      intervalDays: intervalDays ?? this.intervalDays,
      repetitions: repetitions ?? this.repetitions,
      lapses: lapses ?? this.lapses,
      errorWeight: errorWeight ?? this.errorWeight,
      frequencyScore: frequencyScore ?? this.frequencyScore,
      nextReviewAtMs: nextReviewAtMs ?? this.nextReviewAtMs,
      lastReviewedAtMs: lastReviewedAtMs ?? this.lastReviewedAtMs,
      isSuspended: isSuspended ?? this.isSuspended,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'cue_id': cueId,
      'front_de': frontDe,
      'back_translation': backTranslation,
      'cefr_level': cefrLevel,
      'domain_tag': domainTag,
      'is_clinical': isClinical ? 1 : 0,
      'separable_verbs_json': jsonEncode(separableVerbs),
      'verb_prepositions_json': jsonEncode(verbPrepositions),
      'idioms_json': jsonEncode(idioms),
      'synonym_family_json': jsonEncode(synonymFamily),
      'notes': notes,
      'audio_path': audioPath,
      'audio_start_ms': audioStartMs,
      'audio_end_ms': audioEndMs,
      'example_de': exampleDe,
      'example_ar': exampleAr,
      'ease_factor': easeFactor,
      'interval_days': intervalDays,
      'repetitions': repetitions,
      'lapses': lapses,
      'error_weight': errorWeight,
      'frequency_score': frequencyScore,
      'next_review_at_ms': nextReviewAtMs,
      'last_reviewed_at_ms': lastReviewedAtMs,
      'is_suspended': isSuspended ? 1 : 0,
    };
  }

  factory SrsCard.fromMap(Map<String, Object?> map) {
    return SrsCard(
      id: map['id'] as int?,
      cueId: map['cue_id'] as int?,
      frontDe: (map['front_de'] as String?) ?? '',
      backTranslation: (map['back_translation'] as String?) ?? '',
      cefrLevel: (map['cefr_level'] as String?) ?? 'B2',
      domainTag: (map['domain_tag'] as String?) ?? 'Goethe B2',
      isClinical: ((map['is_clinical'] as int?) ?? 0) == 1,
      separableVerbs: _decodeList(map['separable_verbs_json'] as String?),
      verbPrepositions: _decodeList(map['verb_prepositions_json'] as String?),
      idioms: _decodeList(map['idioms_json'] as String?),
      synonymFamily: _decodeList(map['synonym_family_json'] as String?),
      notes: (map['notes'] as String?) ?? '',
      audioPath: map['audio_path'] as String?,
      audioStartMs: (map['audio_start_ms'] as int?) ?? 0,
      audioEndMs: (map['audio_end_ms'] as int?) ?? 0,
      exampleDe: (map['example_de'] as String?) ?? '',
      exampleAr: (map['example_ar'] as String?) ?? '',
      easeFactor: (map['ease_factor'] as num?)?.toDouble() ?? 2.5,
      intervalDays: (map['interval_days'] as int?) ?? 0,
      repetitions: (map['repetitions'] as int?) ?? 0,
      lapses: (map['lapses'] as int?) ?? 0,
      errorWeight: (map['error_weight'] as num?)?.toDouble() ?? 1.0,
      frequencyScore: (map['frequency_score'] as num?)?.toDouble() ?? 1.0,
      nextReviewAtMs: (map['next_review_at_ms'] as int?) ?? 0,
      lastReviewedAtMs: (map['last_reviewed_at_ms'] as int?) ?? 0,
      isSuspended: ((map['is_suspended'] as int?) ?? 0) == 1,
    );
  }

  static List<String> _decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList();
      }
    } catch (_) {}
    return const [];
  }
}
