# ecopoint

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## AI Kamera

Ana Sayfa → **AI Kamera** (`/ai-camera`) sayfası atığın fotoğrafını çeker, AI ile
nesneleri tanır; doğada yok olma süresini ve çevresel zararını gösterir.

API anahtarı varsayılan olarak boştur ve iki şekilde verilebilir:

- **Uygulama içinden:** AI Kamera ekranının sağ üstündeki anahtar simgesi (veya
  "API Anahtarı Ekle") → sağlayıcı (varsayılan Gemini; ücretsiz kotası vardır)
  ve anahtar. Anahtar yalnızca cihazda saklanır.
- **Kod içinden:** `lib/core/config/ai_config.dart` içindeki
  `AiConfig.geminiApiKey` / `AiConfig.openAiApiKey` sabitleri.

Uygulamada girilen anahtar sabitlerden önceliklidir. Anahtar yoksa ağ isteği
yapılmaz. Android'de `INTERNET`, iOS'ta `NSCameraUsageDescription` izinleri
tanımlıdır.
