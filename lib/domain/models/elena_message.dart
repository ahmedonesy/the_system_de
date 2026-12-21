enum ElenaDrillMode {
  contextExplain('Sentence Context', 'Explain grammar, register & clinical nuance'),
  grammarBreakdown('Grammar & Rektion', 'Deep breakdown: cases, Konjunktiv II, Passiv'),
  fspAnamnese('FSP Anamnese', 'Simulate patient intake & empathetic medical phrasing'),
  fspArztbrief('FSP Arztbrief', 'Convert notes into formal Oberarzt German'),
  goetheB2Writing('Goethe B2 Schreiben', 'Evaluate argument structure & Redemittel'),
  goetheB2Speaking('Goethe B2 Sprechen', 'Interactive oral presentation & counter-arguments');

  const ElenaDrillMode(this.title, this.subtitle);

  final String title;
  final String subtitle;
}

class ElenaMessage {
  const ElenaMessage({
    this.id,
    required this.role,
    required this.content,
    required this.mode,
    required this.createdAtMs,
    this.providerName = '',
  });

  final int? id;
  final String role; // 'user' | 'assistant'
  final String content;
  final ElenaDrillMode mode;
  final int createdAtMs;
  final String providerName;

  bool get isUser => role == 'user';

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'role': role,
      'content': content,
      'mode': mode.name,
      'created_at_ms': createdAtMs,
      'provider_name': providerName,
    };
  }

  factory ElenaMessage.fromMap(Map<String, Object?> map) {
    final rawMode = (map['mode'] as String?) ?? 'contextExplain';
    final mode = ElenaDrillMode.values.firstWhere(
      (e) => e.name == rawMode,
      orElse: () => ElenaDrillMode.contextExplain,
    );
    return ElenaMessage(
      id: map['id'] as int?,
      role: (map['role'] as String?) ?? 'assistant',
      content: (map['content'] as String?) ?? '',
      mode: mode,
      createdAtMs: (map['created_at_ms'] as int?) ?? 0,
      providerName: (map['provider_name'] as String?) ?? '',
    );
  }
}
