import 'dart:convert';

import '../../domain/models/ai_extraction.dart';
import '../../domain/models/elena_message.dart';
import 'ai_provider_client.dart';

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
  "grammarSummary": "concise breakdown of syntax, cases, Nebensätze, Konjunktiv/Passiv"
}
''';

  Future<AiExtractionResult> extractLinguistics({
    required String germanText,
    required AiProviderType provider,
    required String model,
    AiCancelToken? cancelToken,
  }) async {
    final raw = await AiProviderClient.instance.generateText(
      provider: provider,
      model: model,
      systemPrompt: _extractionSystemPrompt,
      userPrompt: germanText,
      jsonMode: true,
      useCache: true,
      cancelToken: cancelToken,
    );

    final cleaned = _stripMarkdownJsonFence(raw);
    final decoded = jsonDecode(cleaned) as Map<String, dynamic>;
    return AiExtractionResult.fromJson(
      decoded,
      fallbackSource: germanText,
    );
  }

  Future<String> askElena({
    required ElenaDrillMode mode,
    required String userInput,
    required List<ElenaMessage> recentHistory,
    required AiProviderType provider,
    required String model,
    AiCancelToken? cancelToken,
  }) async {
    final systemPrompt = _buildElenaPrompt(mode);
    final turns = recentHistory
        .where((m) => m.content.trim().isNotEmpty)
        .take(10)
        .map((m) => AiChatTurn(role: m.role, content: m.content))
        .toList();

    return AiProviderClient.instance.generateText(
      provider: provider,
      model: model,
      systemPrompt: systemPrompt,
      userPrompt: userInput,
      history: turns,
      jsonMode: false,
      useCache: false,
      cancelToken: cancelToken,
    );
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
