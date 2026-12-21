import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/models/ai_extraction.dart';

class VaultService {
  VaultService._();
  static final VaultService instance = VaultService._();

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  String _keyName(AiProviderType provider) => 'arise_api_key_${provider.name}';

  Future<void> saveApiKey(AiProviderType provider, String apiKey) async {
    final trimmed = apiKey.trim();
    if (trimmed.isEmpty) {
      await _storage.delete(key: _keyName(provider));
    } else {
      await _storage.write(key: _keyName(provider), value: trimmed);
    }
  }

  Future<String?> getApiKey(AiProviderType provider) async {
    final value = await _storage.read(key: _keyName(provider));
    if (value == null || value.trim().isEmpty) return null;
    return value.trim();
  }

  Future<Map<AiProviderType, bool>> getConfiguredProviders() async {
    final map = <AiProviderType, bool>{};
    for (final provider in AiProviderType.values) {
      final key = await getApiKey(provider);
      map[provider] = key != null && key.isNotEmpty;
    }
    return map;
  }

  Future<void> deleteAllKeys() async {
    for (final provider in AiProviderType.values) {
      await _storage.delete(key: _keyName(provider));
    }
  }
}
