import 'dart:convert';

class SubtitleCue {
  const SubtitleCue({
    this.id,
    required this.lessonId,
    required this.cueIndex,
    required this.startMs,
    required this.endMs,
    required this.textDe,
    this.textAr = '',
    this.textEn = '',
    this.cefrLevel = 'B2',
    this.isClinical = false,
    this.separableVerbs = const [],
    this.verbPrepositions = const [],
    this.idioms = const [],
    this.synonymFamily = const [],
    this.notes = '',
    this.shadowCount = 0,
    this.lastShadowedMs = 0,
    this.recordingPath,
  });

  final int? id;
  final int lessonId;
  final int cueIndex;
  final int startMs;
  final int endMs;
  final String textDe;
  final String textAr;
  final String textEn;
  final String cefrLevel;
  final bool isClinical;
  final List<String> separableVerbs;
  final List<String> verbPrepositions;
  final List<String> idioms;
  final List<String> synonymFamily;
  final String notes;
  final int shadowCount;
  final int lastShadowedMs;
  final String? recordingPath;

  int get durationMs => (endMs - startMs).clamp(0, 600000);

  SubtitleCue copyWith({
    int? id,
    int? lessonId,
    int? cueIndex,
    int? startMs,
    int? endMs,
    String? textDe,
    String? textAr,
    String? textEn,
    String? cefrLevel,
    bool? isClinical,
    List<String>? separableVerbs,
    List<String>? verbPrepositions,
    List<String>? idioms,
    List<String>? synonymFamily,
    String? notes,
    int? shadowCount,
    int? lastShadowedMs,
    String? recordingPath,
  }) {
    return SubtitleCue(
      id: id ?? this.id,
      lessonId: lessonId ?? this.lessonId,
      cueIndex: cueIndex ?? this.cueIndex,
      startMs: startMs ?? this.startMs,
      endMs: endMs ?? this.endMs,
      textDe: textDe ?? this.textDe,
      textAr: textAr ?? this.textAr,
      textEn: textEn ?? this.textEn,
      cefrLevel: cefrLevel ?? this.cefrLevel,
      isClinical: isClinical ?? this.isClinical,
      separableVerbs: separableVerbs ?? this.separableVerbs,
      verbPrepositions: verbPrepositions ?? this.verbPrepositions,
      idioms: idioms ?? this.idioms,
      synonymFamily: synonymFamily ?? this.synonymFamily,
      notes: notes ?? this.notes,
      shadowCount: shadowCount ?? this.shadowCount,
      lastShadowedMs: lastShadowedMs ?? this.lastShadowedMs,
      recordingPath: recordingPath ?? this.recordingPath,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'lesson_id': lessonId,
      'cue_index': cueIndex,
      'start_ms': startMs,
      'end_ms': endMs,
      'text_de': textDe,
      'text_ar': textAr,
      'text_en': textEn,
      'cefr_level': cefrLevel,
      'is_clinical': isClinical ? 1 : 0,
      'separable_verbs_json': jsonEncode(separableVerbs),
      'verb_prepositions_json': jsonEncode(verbPrepositions),
      'idioms_json': jsonEncode(idioms),
      'synonym_family_json': jsonEncode(synonymFamily),
      'notes': notes,
      'shadow_count': shadowCount,
      'last_shadowed_ms': lastShadowedMs,
      'recording_path': recordingPath,
    };
  }

  factory SubtitleCue.fromMap(Map<String, Object?> map) {
    return SubtitleCue(
      id: map['id'] as int?,
      lessonId: (map['lesson_id'] as int?) ?? 0,
      cueIndex: (map['cue_index'] as int?) ?? 0,
      startMs: (map['start_ms'] as int?) ?? 0,
      endMs: (map['end_ms'] as int?) ?? 0,
      textDe: (map['text_de'] as String?) ?? '',
      textAr: (map['text_ar'] as String?) ?? '',
      textEn: (map['text_en'] as String?) ?? '',
      cefrLevel: (map['cefr_level'] as String?) ?? 'B2',
      isClinical: ((map['is_clinical'] as int?) ?? 0) == 1,
      separableVerbs: _decodeList(map['separable_verbs_json'] as String?),
      verbPrepositions: _decodeList(map['verb_prepositions_json'] as String?),
      idioms: _decodeList(map['idioms_json'] as String?),
      synonymFamily: _decodeList(map['synonym_family_json'] as String?),
      notes: (map['notes'] as String?) ?? '',
      shadowCount: (map['shadow_count'] as int?) ?? 0,
      lastShadowedMs: (map['last_shadowed_ms'] as int?) ?? 0,
      recordingPath: map['recording_path'] as String?,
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
