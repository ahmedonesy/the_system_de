import 'dart:convert';

import '../../domain/models/ai_extraction.dart';
import '../../domain/models/elena_message.dart';
import '../../domain/models/subtitle_cue.dart';
import 'ai_provider_client.dart';

class AiExtractedVocab {
  const AiExtractedVocab({
    required this.wordDe,
    required this.meaningAr,
    required this.wordType,
    required this.cefrLevel,
    required this.notes,
  });

  final String wordDe;
  final String meaningAr;
  final String wordType;
  final String cefrLevel;
  final String notes;
}

class AiPipelineService {
  AiPipelineService._();
  static final AiPipelineService instance = AiPipelineService._();

  static const String _extractionSystemPrompt = '''
You are ARISE Linguistic Extractor for German B2/C1, Goethe-Zertifikat B2, and Medical Fachsprachenprüfung (FSP).
Analyze the provided German sentence or short clinical passage and return ONLY valid JSON with this exact schema:
{
  "sourceText": "original German text",
  "cefrLevel": "A1|A2|B1|B2|C1",
  "domainTag": "FSP Clinical|Goethe B2|General",
  "isClinical": true,
  "translationAr": "natural Arabic translation",
  "translationEn": "natural English translation",
  "separableVerbs": ["prefix|stem (e.g. auf|nehmen)"],
  "verbPrepositions": ["verb + prep + Case (e.g. leiden unter + Dativ)"],
  "redewendungen": ["idiomatic expressions or fixed Redemittel"],
  "synonymClusters": ["verb-family or clinical/general synonym cluster"],
  "grammarSummary": "concise breakdown of syntax, cases, Nebensätze, Konjunktiv/Passiv",
  "keyVocab": [
    {"wordDe": "leiden unter (+Dat)", "meaningAr": "يعاني من", "wordType": "Verb+Präp", "cefrLevel": "B2"}
  ]
}
''';

  Future<(AiExtractionResult, List<AiExtractedVocab>)> extractLinguisticsDetailed({
    required String germanText,
    required AiProviderType provider,
    required Map<AiProviderType, String> modelsByProvider,
    AiCancelToken? cancelToken,
  }) async {
    final (raw, _, _) =
        await AiProviderClient.instance.generateTextWithFailover(
      primaryProvider: provider,
      modelsByProvider: modelsByProvider,
      systemPrompt: _extractionSystemPrompt,
      userPrompt: germanText,
      jsonMode: true,
      useCache: true,
      cancelToken: cancelToken,
    );

    final cleaned = _stripMarkdownJsonFence(raw);
    final decoded = jsonDecode(cleaned) as Map<String, dynamic>;
    final result = AiExtractionResult.fromJson(
      decoded,
      fallbackSource: germanText,
    );

    final vocabList = <AiExtractedVocab>[];
    final rawVocab = decoded['keyVocab'];
    if (rawVocab is List) {
      for (final item in rawVocab) {
        if (item is Map<String, dynamic>) {
          final w = (item['wordDe'] ?? '').toString().trim();
          final m = (item['meaningAr'] ?? '').toString().trim();
          if (w.isNotEmpty) {
            vocabList.add(
              AiExtractedVocab(
                wordDe: w,
                meaningAr: m,
                wordType: (item['wordType'] ?? 'Ausdruck').toString().trim(),
                cefrLevel:
                    (item['cefrLevel'] ?? result.cefrLevel).toString().trim(),
                notes: result.grammarSummary,
              ),
            );
          }
        }
      }
    }
    return (result, vocabList);
  }

  Future<AiExtractionResult> extractLinguistics({
    required String germanText,
    required AiProviderType provider,
    required String model,
    AiCancelToken? cancelToken,
  }) async {
    final (res, _) = await extractLinguisticsDetailed(
      germanText: germanText,
      provider: provider,
      modelsByProvider: {provider: model},
      cancelToken: cancelToken,
    );
    return res;
  }

  /// Translates a batch of [SubtitleCue]s into Arabic while preserving cue indices.
  Future<List<SubtitleCue>> translateCuesBatch({
    required List<SubtitleCue> cues,
    required AiProviderType provider,
    required Map<AiProviderType, String> modelsByProvider,
    AiCancelToken? cancelToken,
  }) async {
    if (cues.isEmpty) return cues;
    final updated = List<SubtitleCue>.from(cues);

    const chunkSize = 18;
    for (var start = 0; start < updated.length; start += chunkSize) {
      if (cancelToken?.isCancelled == true) break;
      final end = (start + chunkSize).clamp(0, updated.length);
      final slice = updated.sublist(start, end);
      final payload = [
        for (var i = 0; i < slice.length; i++)
          {'i': i, 'de': slice[i].textDe},
      ];

      final (raw, _, _) =
          await AiProviderClient.instance.generateTextWithFailover(
        primaryProvider: provider,
        modelsByProvider: modelsByProvider,
        systemPrompt:
            'Translate German subtitle cues to concise natural Arabic. Return ONLY JSON: {"items":[{"i":0,"ar":"..."}]}',
        userPrompt: jsonEncode(payload),
        jsonMode: true,
        useCache: true,
        cancelToken: cancelToken,
      );

      try {
        final decoded =
            jsonDecode(_stripMarkdownJsonFence(raw)) as Map<String, dynamic>;
        final items = decoded['items'];
        if (items is List) {
          for (final item in items) {
            if (item is Map<String, dynamic>) {
              final idx = item['i'] as int?;
              final ar = (item['ar'] ?? '').toString().trim();
              if (idx != null && idx >= 0 && idx < slice.length && ar.isNotEmpty) {
                updated[start + idx] = updated[start + idx].copyWith(textAr: ar);
              }
            }
          }
        }
      } catch (_) {}
    }
    return updated;
  }

  Future<String> askElena({
    required ElenaDrillMode mode,
    required String userInput,
    required List<ElenaMessage> recentHistory,
    required AiProviderType provider,
    required String model,
    Map<AiProviderType, String>? modelsByProvider,
    AiCancelToken? cancelToken,
  }) async {
    final systemPrompt = _buildElenaPrompt(mode);
    final turns = recentHistory
        .where((m) => m.content.trim().isNotEmpty)
        .take(10)
        .map((m) => AiChatTurn(role: m.role, content: m.content))
        .toList();

    final (reply, _, _) =
        await AiProviderClient.instance.generateTextWithFailover(
      primaryProvider: provider,
      modelsByProvider: modelsByProvider ?? {provider: model},
      systemPrompt: systemPrompt,
      userPrompt: userInput,
      history: turns,
      jsonMode: false,
      useCache: false,
      cancelToken: cancelToken,
    );
    return reply;
  }

  String _buildElenaPrompt(ElenaDrillMode mode) {
    const baseIdentity =
        'You are Elena, an elite German C1 & Medical Fachsprachenprüfung (FSP) coach inside ARISE • THE SYSTEM DE. '
        'Be structured, concise, encouraging, and clinically/grammatically exact. '
        'Highlight separable verbs, verb-preposition government (Rektion), and Arabic/English clarifications when helpful.';

    switch (mode) {
      case ElenaDrillMode.contextExplain:
        return '$baseIdentity\nMode: Sentence Context. Explain meaning, register (Umgangssprache vs Arzt-Patient vs Fachsprache), key verbs with prepositions, and natural shadowing rhythm.';
      case ElenaDrillMode.grammarBreakdown:
        return '$baseIdentity\nMode: Grammar & Rektion. Break down sentence topology (Vorfeld, linke/rechte Satzklammer), Kasus, Konjunktiv II, Passiv/Ersatzformen, and separable prefixes.';
      case ElenaDrillMode.fspAnamnese:
        return '$baseIdentity\nMode: FSP Anamnese Simulator. Act as a German patient or FSP examiner. Evaluate the user\'s German medical questions for empathy, clarity (avoiding unexplained Latin to patients), and follow up realistically.';
      case ElenaDrillMode.fspArztbrief:
        return '$baseIdentity\nMode: FSP Arztbrief Trainer. Convert clinical notes into formal German Arztbrief prose (Nominalstil, Passiv, medical terminology + lay equivalents).';
      case ElenaDrillMode.goetheB2Writing:
        return '$baseIdentity\nMode: Goethe-Zertifikat B2 Schreiben Coach. Grade coherence, Redemittel, Konnektoren (deshalb, darüber hinaus, einerseits/andererseits), and correct errors directly.';
      case ElenaDrillMode.goetheB2Speaking:
        return '$baseIdentity\nMode: Goethe-Zertifikat B2 Sprechen Coach. Practice Teil 1 Vortrag & Teil 2 Diskussion with strong C1-leaning transitions and counter-arguments.';
    }
  }

  String _stripMarkdownJsonFence(String raw) {
    var trimmed = raw.trim();
    if (trimmed.startsWith('```')) {
      final firstNewline = trimmed.indexOf('\n');
      if (firstNewline != -1) {
        trimmed = trimmed.substring(firstNewline + 1);
      }
      if (trimmed.endsWith('```')) {
        trimmed = trimmed.substring(0, trimmed.length - 3);
      }
    }
    return trimmed.trim();
  }
}
