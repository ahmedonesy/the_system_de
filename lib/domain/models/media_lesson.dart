enum MediaSourceType {
  video,
  audio,
  textOnly,
}

class MediaLesson {
  const MediaLesson({
    this.id,
    required this.title,
    required this.sourceType,
    this.localMediaPath,
    this.remoteUrl,
    this.durationMs = 0,
    this.domainTag = 'Goethe B2',
    this.cefrLevel = 'B2',
    required this.createdAtMs,
    this.lastPlayedMs = 0,
    this.cueCount = 0,
  });

  final int? id;
  final String title;
  final MediaSourceType sourceType;
  final String? localMediaPath;
  final String? remoteUrl;
  final int durationMs;
  final String domainTag;
  final String cefrLevel;
  final int createdAtMs;
  final int lastPlayedMs;
  final int cueCount;

  bool get hasMedia =>
      localMediaPath != null && localMediaPath!.trim().isNotEmpty;

  MediaLesson copyWith({
    int? id,
    String? title,
    MediaSourceType? sourceType,
    String? localMediaPath,
    String? remoteUrl,
    int? durationMs,
    String? domainTag,
    String? cefrLevel,
    int? createdAtMs,
    int? lastPlayedMs,
    int? cueCount,
  }) {
    return MediaLesson(
      id: id ?? this.id,
      title: title ?? this.title,
      sourceType: sourceType ?? this.sourceType,
      localMediaPath: localMediaPath ?? this.localMediaPath,
      remoteUrl: remoteUrl ?? this.remoteUrl,
      durationMs: durationMs ?? this.durationMs,
      domainTag: domainTag ?? this.domainTag,
      cefrLevel: cefrLevel ?? this.cefrLevel,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      lastPlayedMs: lastPlayedMs ?? this.lastPlayedMs,
      cueCount: cueCount ?? this.cueCount,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'source_type': sourceType.name,
      'local_media_path': localMediaPath,
      'remote_url': remoteUrl,
      'duration_ms': durationMs,
      'domain_tag': domainTag,
      'cefr_level': cefrLevel,
      'created_at_ms': createdAtMs,
      'last_played_ms': lastPlayedMs,
    };
  }

  factory MediaLesson.fromMap(Map<String, Object?> map) {
    final rawType = (map['source_type'] as String?) ?? 'video';
    final type = MediaSourceType.values.firstWhere(
      (e) => e.name == rawType,
      orElse: () => MediaSourceType.video,
    );
    return MediaLesson(
      id: map['id'] as int?,
      title: (map['title'] as String?) ?? 'Untitled Lesson',
      sourceType: type,
      localMediaPath: map['local_media_path'] as String?,
      remoteUrl: map['remote_url'] as String?,
      durationMs: (map['duration_ms'] as int?) ?? 0,
      domainTag: (map['domain_tag'] as String?) ?? 'Goethe B2',
      cefrLevel: (map['cefr_level'] as String?) ?? 'B2',
      createdAtMs: (map['created_at_ms'] as int?) ?? 0,
      lastPlayedMs: (map['last_played_ms'] as int?) ?? 0,
      cueCount: (map['cue_count'] as int?) ?? 0,
    );
  }
}
