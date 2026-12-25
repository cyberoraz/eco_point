# EcoPoint + EcoCollect — Geri Dönüşüm Puan Sistemi (MVP)

Çevrimdışı çalışan, iki uygulamalı geri dönüşüm puan sistemi:

- **EcoPoint** 🟢 (öğrenci): Profil oluşturur, kimlik QR'ını gösterir, görevliden gelen
  teslimat makbuzu QR'ını okutur, puan kazanır, ödül mağazasından harcar.
- **EcoCollect** 🔵 (görevli): Öğrenci kimlik QR'ını okur, atık türü + ağırlık girer,
  kaydı yerel veritabanına yazar ve makbuz QR'ı üretir. Raporlar geçmişe bakar.

> İki uygulama normal akışta hiçbir sunucuya bağlanmaz; tüm veri (Hive + SharedPreferences)
> yalnızca cihazda saklanır. Öğrenci ve görevli telefonlarında ayrı ayrı kurulur.
> Tek istisna EcoPoint'teki **AI Kamera** sayfasıdır: yalnızca kullanıcı bir API anahtarı
> girerse fotoğraf Gemini/OpenAI servisine gönderilir; anahtar girilmezse ağ isteği yapılmaz.

## AI Kamera (EcoPoint)

Ana Sayfa'daki **AI Kamera** kartı `/ai-camera` sayfasını açar. Kullanıcı atığın
fotoğrafını çeker; AI, fotoğraftaki nesneleri adlarıyla listeler, mümkünse fotoğraf
üzerinde kutularla işaretler ve her nesne için **doğada yok olma süresini** ve
**çevresel zararını (1–10)** gösterir. Sonuç dili uygulamanın diline (`tk`/`ru`/`en`) uyar.

API anahtarı kod içine gömülü değildir; iki yolla verilir:

1. **Uygulama içinden (önerilen):** AI Kamera ekranındaki anahtar simgesi veya
   "API Anahtarı Ekle" → sağlayıcı (varsayılan **Gemini**, ücretsiz kotası vardır;
   isteğe bağlı OpenAI) ve anahtar. Anahtar yalnızca cihazda `SharedPreferences`'ta saklanır.
2. **Kod içinden:** `ecopoint/lib/core/config/ai_config.dart` içindeki
   `AiConfig.geminiApiKey` / `AiConfig.openAiApiKey` sabitleri doldurulur. Uygulamada
   girilen anahtar bu sabitlerden önceliklidir.

AI çıktısı bilgilendirme amaçlı bir tahmindir; kesin ölçüm değildir.

## Uygulama akışı (QR el sıkışması)

1. Öğrenci EcoPoint'te profil oluşturur → **Profil** sekmesinde kimlik QR'ı oluşur
   (`{"type":"student", "studentId", "name", "className"}`).
2. Görevli EcoCollect'te **Teslimat** sekmesinden bu QR'ı okutur — yalnızca
   `type == "student"` kabul edilir, isim + sınıf + ID doğrulama kartında gösterilir.
3. Görevli atık türü seçer, elle kilogram girer → canlı puan önizlemesi görünür
   (`puan = gram × puanOranı / 1000`, `.round()` ile yuvarlanır).
4. "Kaydet ve Makbuz QR Göster" → kayıt **önce** Hive'a yazılır, ardından üretim
   makbuzu QR ekranda gösterilir
   (`{"type":"collection_receipt", "transactionId": uuid, "weightGrams", "points", ...}`).
5. Öğrenci EcoPoint > Ana Sayfa > **QR ile Puan Al** ile makbuzu okutur. Kayıt
   `transactionId` ile tekilleştirilir (çift puan engeli), başka öğrenciye aitse
   reddedilir. Puan + bildirim + rozet işlendikten sonra başarı ekranı açılır.
6. Öğrenci puanını **Ödülleri** mağazasında harcayabilir (stok/bakiye kontrolü,
   tek atomik işlemde dips + sipariş).

## Kurulum ve çalıştırma

Gereksinimler: Flutter (test edilen sürüm 3.47.6 / Dart 3.13.5), Android SDK.

```bash
# EcoPoint (öğrenci)
cd ecopoint
flutter pub get
flutter run            # ya da flutter build apk --release

# EcoCollect (görevli) — kamera izni AndroidManifest.xml'de hazır
cd ../ecocollect
flutter pub get
flutter run            # ya da flutter build apk --release
```

Uygulamaları iki ayrı cihaza kurun (QR akışı iki cihaz gerektirir).

## Testler

```bash
cd ecopoint   && flutter test   # 74 test
cd ecocollect && flutter test   # 43 test
```

Kapsam: QR ayrıştırma/reddi, negatif ağırlık/puan, yabancı öğrenci reddi,
`transactionId` tekrarı (çift puan sıfır), puan hesabı (2600 g × 100 = 260),
yetersiz bakiye, stok yok, satış dışı ürün, kalıcılık, JSON yedek yuvarlaması,
masa üstü oran değişiminin geçmiş kayıtları etkilememesi; AI Kamera için JSON
ayrıştırma, Gemini/OpenAI istek ve hata eşleme, ayar deposu, cubit, sonuç
ekranı ve biçimlendirme testleri.

## Ortak format + kurallar

- `core/qr/qr_payload.dart` + `qr_codec.dart`: iki uygulamada **birebir aynı** dosya.
- Puan kuralı: `core/services/points_rule.dart` (iki tarafta aynı, tam sayı gram).
- **Tekilleştirme:** aynı `transactionId` ikinci kez puanlanmaz.
- **Yanlış öğrenci:** makbuz `studentId`, aktif profille eşleşmiyorsa reddedilir.
- **Oranlar:** sadece EcoCollect Ayarlar'dan değişir; geçmiş kayıtlara dokunulmaz.
- **Ödül satın alma:** bakiye düşümü + stok azaltma + sipariş tek işlemde.

## Klasörler

```
ecopoint/    Flutter app — öğrenci
ecocollect/  Flutter app — görevli
```

## MVP güvenlik notu

Bu MVP kurumsal bir doğrulama sistemi değildir: makbuz QR'ı imzasızdır, kopyalanıp
başka cihaza taşınabilir; EcoCollect'deki görevli profili parolasız ve yalnızca yerel
bir çalışma kimliğidir. Gerçek üretimde makbuzlara imza/HMAC veya merkezi
kimlik doğrulama sistemi eklenecektir.
