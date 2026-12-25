/// EcoPoint AI Kamera yapılandırması.
///
/// API anahtarları bilerek BOŞ bırakılmıştır. Kendi anahtarını iki yoldan biriyle
/// ekleyebilirsin:
///
/// 1) Aşağıdaki [geminiApiKey] (varsayılan sağlayıcı) veya [openAiApiKey]
///    sabitinin tırnakları arasına anahtarını yaz.
/// 2) Uygulamada AI Kamera ekranındaki dişli simgesine dokunup "AI Ayarları"
///    penceresinden sağlayıcıyı seç ve anahtarı yapıştır.
///
/// Uygulamadan kaydedilen anahtar cihazda saklanır ve buradaki sabitten önceliklidir.
abstract final class AiConfig {
  /// Google Gemini API anahtarı — https://aistudio.google.com/apikey
  /// Varsayılan sağlayıcı Gemini'dir.
  static const String geminiApiKey = '';

  /// OpenAI API anahtarı — https://platform.openai.com/api-keys
  /// OpenAI kullanmak için AI Ayarları'ndan sağlayıcıyı OpenAI yap.
  static const String openAiApiKey = '';

  /// Kullanılan görsel model adları.
  static const String geminiModel = 'gemini-2.5-flash';
  static const String openAiModel = 'gpt-4o-mini';
}
