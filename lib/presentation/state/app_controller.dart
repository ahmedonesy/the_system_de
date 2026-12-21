import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/ai_extraction.dart';
import '../../domain/models/elena_message.dart';
import '../../domain/models/media_lesson.dart';
import '../../domain/models/player_stats.dart';
import '../../domain/models/srs_card.dart';
import '../../domain/models/subtitle_cue.dart';
import '../../domain/services/srs_engine.dart';
import '../../data/local/database_service.dart';
import '../../data/local/media_storage_service.dart';
import '../../data/local/vault_service.dart';

class AppController extends ChangeNotifier {
  AppController._();
  static final AppController instance = AppController._();

  static const String _prefProvider = 'arise_ai_provider';
  static const String _prefModelPrefix = 'arise_ai_model_';

  bool isInitialized = false;
  PlayerStats stats = const PlayerStats();
  List<MediaLesson> lessons = [];
  List<SrsCard> dueCards = [];
  int totalCards = 0;
  List<ElenaMessage> elenaMessages = [];
  StorageQuotaStatus quotaStatus = const StorageQuotaStatus(
    usedBytes: 0,
    quotaBytes: MediaStorageService.defaultQuotaBytes,
    fileCount: 0,
  );

  AiProviderType activeProvider = AiProviderType.gemini;
  final Map<AiProviderType, String> providerModels = {
    AiProviderType.gemini: AiProviderType.gemini.defaultModel,
    AiProviderType.groq: AiProviderType.groq.defaultModel,
    AiProviderType.openrouter: AiProviderType.openrouter.defaultModel,
  };
  Map<AiProviderType, bool> configuredProviders = {};

  String get activeModel =>
      providerModels[activeProvider] ?? activeProvider.defaultModel;

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final savedProv = prefs.getString(_prefProvider);
    if (savedProv != null) {
      activeProvider = AiProviderType.values.firstWhere(
        (e) => e.name == savedProv,
        orElse: () => AiProviderType.gemini,
      );
    }
    for (final p in AiProviderType.values) {
      final m = prefs.getString('$_prefModelPrefix${p.name}');
      if (m != null && m.trim().isNotEmpty) {
        providerModels[p] = m.trim();
      }
    }

    await refreshAll();
    isInitialized = true;
    notifyListeners();
  }

  Future<void> refreshAll() async {
    final db = DatabaseService.instance;
    stats = await db.getPlayerStats();
    lessons = await db.getLessons();
    dueCards = await db.getDueCards(limit: 50);
    totalCards = await db.countTotalCards();
    elenaMessages = await db.getElenaHistory(limit: 60);
    quotaStatus = await MediaStorageService.instance.getQuotaStatus();
    configuredProviders = await VaultService.instance.getConfiguredProviders();
    notifyListeners();
  }

  Future<void> setActiveProvider(AiProviderType provider) async {
    activeProvider = provider;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefProvider, provider.name);
    notifyListeners();
  }

  Future<void> setProviderModel(AiProviderType provider, String model) async {
    final clean = model.trim().isEmpty ? provider.defaultModel : model.trim();
    providerModels[provider] = clean;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_prefModelPrefix${provider.name}', clean);
    notifyListeners();
  }

  Future<void> saveApiKey(AiProviderType provider, String key) async {
    await VaultService.instance.saveApiKey(provider, key);
    configuredProviders = await VaultService.instance.getConfiguredProviders();
    notifyListeners();
  }

  Future<int> awardShadowingXp({
    required SubtitleCue cue,
    int xpAmount = 15,
  }) async {
    final updatedCue = cue.copyWith(
      shadowCount: cue.shadowCount + 1,
      lastShadowedMs: DateTime.now().millisecondsSinceEpoch,
    );
    await DatabaseService.instance.updateCue(updatedCue);

    final nextStats = SrsEngine.applyXp(
      current: stats,
      xpDelta: xpAmount,
      now: DateTime.now(),
      incrementShadowed: true,
    );
    stats = nextStats;
    await DatabaseService.instance.savePlayerStats(nextStats);
    notifyListeners();
    return xpAmount;
  }

  Future<SrsReviewOutcome> submitSrsReview({
    required SrsCard card,
    required SrsRating rating,
  }) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final outcome = SrsEngine.reviewCard(
      card: card,
      rating: rating,
      nowMs: nowMs,
    );

    await DatabaseService.instance.updateSrsCard(outcome.updatedCard);

    final nextStats = SrsEngine.applyXp(
      current: stats,
      xpDelta: outcome.xpAwarded,
      now: DateTime.now(),
      incrementReviewed: true,
    );
    stats = nextStats;
    await DatabaseService.instance.savePlayerStats(nextStats);

    dueCards.removeWhere((c) => c.id == card.id);
    if (outcome.requeueImmediately) {
      // Error-weighted re-queue a few positions ahead so the learner fixes mistakes right away
      final insertPos = dueCards.length >= 2 ? 2 : dueCards.length;
      dueCards.insert(insertPos, outcome.updatedCard);
    }

    notifyListeners();
    return outcome;
  }

  Future<void> addElenaMessage(ElenaMessage msg) async {
    final id = await DatabaseService.instance.insertElenaMessage(msg);
    elenaMessages.add(
      ElenaMessage(
        id: id,
        role: msg.role,
        content: msg.content,
        mode: msg.mode,
        createdAtMs: msg.createdAtMs,
        providerName: msg.providerName,
      ),
    );
    notifyListeners();
  }

  Future<void> clearElenaHistory() async {
    await DatabaseService.instance.clearElenaHistory();
    elenaMessages.clear();
    notifyListeners();
  }
}
