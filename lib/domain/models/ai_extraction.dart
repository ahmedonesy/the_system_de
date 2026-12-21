enum AiProviderType {
  gemini('Gemini (Google AI Studio)', 'gemini-2.5-flash'),
  groq('Groq', 'llama-3.3-70b-versatile'),
  openrouter('OpenRouter', 'deepseek/deepseek-chat-v3-0324');

  const AiProviderType(this.displayName, this.defaultModel);

  final String displayName;
  final String defaultModel;
}

class AiCancelToken {
  bool _isCancelled = false;
  final List<void Function()> _listeners = [];

  bool get isCancelled => _isCancelled;

  void addListener(void Function() listener) {
    if (_isCancelled) {
      listener();
      return;
    }
    _listeners.add(listener);
  }

  void cancel() {
    if (_isCancelled) return;
    _isCancelled = true;
    for (final listener in List<void Function()>.from(_listeners)) {
      listener();
    }
    _listeners.clear();
  }
}

class AiExtractionResult {
  const AiExtractionResult({
    required this.sourceText,
    required this.cefrLevel,
    required this.domainTag,
    required this.isClinical,
    required this.translationAr,
    required this.translationEn,
    required this.separableVerbs,
    required this.verbPrepositions,
    required this.redewendungen,
    required this.synonymClusters,
    required this.grammarSummary,
    this.fromCache = false,
  });

  final String sourceText;
  final String cefrLevel;
  final String domainTag;
  final bool isClinical;
  final String translationAr;
  final String translationEn;
  final List<String> separableVerbs;
  final List<String> verbPrepositions;
  final List<String> redewendungen;
  final List<String> synonymClusters;
  final String grammarSummary;
  final bool fromCache;

  AiExtractionResult copyWith({bool? fromCache}) {
    return AiExtractionResult(
      sourceText: sourceText,
      cefrLevel: cefrLevel,
      domainTag: domainTag,
      isClinical: isClinical,
      translationAr: translationAr,
      translationEn: translationEn,
      separableVerbs: separableVerbs,
      verbPrepositions: verbPrepositions,
      redewendungen: redewendungen,
      synonymClusters: synonymClusters,
      grammarSummary: grammarSummary,
      fromCache: fromCache ?? this.fromCache,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sourceText': sourceText,
      'cefrLevel': cefrLevel,
      'domainTag': domainTag,
      'isClinical': isClinical,
      'translationAr': translationAr,
      'translationEn': translationEn,
      'separableVerbs': separableVerbs,
      'verbPrepositions': verbPrepositions,
      'redewendungen': redewendungen,
      'synonymClusters': synonymClusters,
      'grammarSummary': grammarSummary,
    };
  }

  factory AiExtractionResult.fromJson(
    Map<String, dynamic> json, {
    String fallbackSource = '',
    bool fromCache = false,
  }) {
    List<String> strList(dynamic value) {
      if (value is List) {
        return value.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
      }
      return const [];
    }

    return AiExtractionResult(
      sourceText: (json['sourceText'] as String?) ?? fallbackSource,
      cefrLevel: (json['cefrLevel'] as String?) ?? 'B2',
      domainTag: (json['domainTag'] as String?) ?? 'Goethe B2',
      isClinical: json['isClinical'] == true,
      translationAr: (json['translationAr'] as String?) ?? '',
      translationEn: (json['translationEn'] as String?) ?? '',
      separableVerbs: strList(json['separableVerbs']),
      verbPrepositions: strList(json['verbPrepositions']),
      redewendungen: strList(json['redewendungen']),
      synonymClusters: strList(json['synonymClusters']),
      grammarSummary: (json['grammarSummary'] as String?) ?? '',
      fromCache: fromCache,
    );
  }
}
