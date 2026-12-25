import 'package:shared_preferences/shared_preferences.dart';

import '../config/ai_config.dart';
import 'ai_vision_service.dart';

/// AI Kamera için desteklenen sağlayıcılar.
enum AiProvider {
  gemini,
  openai;

  String get label => switch (this) {
    AiProvider.gemini => 'Gemini',
    AiProvider.openai => 'OpenAI',
  };
}

/// AI ayarlarının değişmez anlık görüntüsü.
class AiSettings {
  const AiSettings({
    this.provider = AiProvider.gemini,
    this.geminiApiKey = AiConfig.geminiApiKey,
    this.openAiApiKey = AiConfig.openAiApiKey,
  });

  final AiProvider provider;
  final String geminiApiKey;
  final String openAiApiKey;

  String apiKeyFor(AiProvider provider) => switch (provider) {
    AiProvider.gemini => geminiApiKey,
    AiProvider.openai => openAiApiKey,
  };

  /// Seçili sağlayıcının kullanılacak anahtarı.
  String get activeApiKey => apiKeyFor(provider).trim();

  bool get hasApiKey => activeApiKey.isNotEmpty;

  AiSettings copyWith({
    AiProvider? provider,
    String? geminiApiKey,
    String? openAiApiKey,
  }) {
    return AiSettings(
      provider: provider ?? this.provider,
      geminiApiKey: geminiApiKey ?? this.geminiApiKey,
      openAiApiKey: openAiApiKey ?? this.openAiApiKey,
    );
  }
}

/// AI sağlayıcı seçimini ve API anahtarlarını cihazda (SharedPreferences)
/// saklar. Kayıtlı anahtar yoksa [AiConfig] içindeki boş sabitlere düşer.
class AiSettingsStore {
  static const String providerPref = 'ai_provider';
  static const String geminiKeyPref = 'ai_gemini_api_key';
  static const String openAiKeyPref = 'ai_openai_api_key';

  AiSettings _settings = const AiSettings();

  AiSettings get settings => _settings;

  /// Kayıtlı ayarları yükler. Uygulama açılışında bir kez çağrılır.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _settings = _read(prefs);
  }

  /// Seçili sağlayıcı için anahtarı kaydeder. Boş anahtar, o sağlayıcının
  /// anahtarını temizler (config sabitine geri dönülmez).
  Future<void> save({
    required AiProvider provider,
    required String apiKey,
  }) async {
    final trimmed = apiKey.trim();
    final updated = switch (provider) {
      AiProvider.gemini => _settings.copyWith(
        provider: provider,
        geminiApiKey: trimmed,
      ),
      AiProvider.openai => _settings.copyWith(
        provider: provider,
        openAiApiKey: trimmed,
      ),
    };
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(providerPref, provider.name);
    await prefs.setString(
      provider == AiProvider.gemini ? geminiKeyPref : openAiKeyPref,
      trimmed,
    );
    _settings = updated;
  }

  /// Seçili sağlayıcı ve anahtarla istek yapacak servisi üretir.
  /// Anahtar yoksa [AiFailureKind.missingKey] fırlatır.
  AiVisionService createService() {
    final current = _settings;
    if (!current.hasApiKey) {
      throw const AiVisionException(AiFailureKind.missingKey);
    }
    return switch (current.provider) {
      AiProvider.gemini => GeminiVisionService(apiKey: current.activeApiKey),
      AiProvider.openai => OpenAiVisionService(apiKey: current.activeApiKey),
    };
  }

  AiSettings _read(SharedPreferences prefs) {
    final providerName = prefs.getString(providerPref);
    final provider = AiProvider.values.firstWhere(
      (p) => p.name == providerName,
      orElse: () => AiProvider.gemini,
    );
    // Kayıt varsa (boş dahi olsa) o kullanılır; yoksa config sabiti geçerlidir.
    final gemini = prefs.containsKey(geminiKeyPref)
        ? (prefs.getString(geminiKeyPref) ?? '')
        : AiConfig.geminiApiKey;
    final openAi = prefs.containsKey(openAiKeyPref)
        ? (prefs.getString(openAiKeyPref) ?? '')
        : AiConfig.openAiApiKey;
    return AiSettings(
      provider: provider,
      geminiApiKey: gemini,
      openAiApiKey: openAi,
    );
  }
}
