# EcoPoint / EcoCollect — Proje Rehberi

Bu belge, çalışma alanındaki iki Flutter uygulamasının amacını, ekranlarını,
tasarım renklerini, veri akışını ve temel iş kurallarını kaynak koduna göre
özetler. `ecopoint/` öğrenci uygulaması; `ecocollect/` ise geri dönüşüm
teslimatını kaydeden görevli uygulamasıdır.

## 1. Projenin amacı ve kapsamı

EcoPoint, öğrencilerin geri dönüştürülebilir atık teslimatlarını puana
dönüştürmelerini; puan, seviye, rozet ve ödül ilerlemelerini takip etmelerini
sağlar. EcoCollect, görevlinin öğrenci kimlik QR kodunu taramasını, atık türü
ve ağırlık girmesini, teslimatı yerel olarak kaydetmesini ve öğrencinin
EcoPoint'te okutacağı makbuz QR kodunu üretmesini sağlar.

İki uygulama aynı telefon içinde birbirine bağlanmaz ve sunucu/API kullanmaz.
Veriler Hive yerel veritabanlarında, tema tercihi gibi bazı ayarlar ise
SharedPreferences'ta cihaz üzerinde saklanır. EcoPoint ve EcoCollect'i
ayrı cihazlara kurarak QR kodlarını cihazlar arasında okutmak ana kullanım
akışıdır. Çevrimdışı çalışırlar; cihazlar arasında otomatik senkronizasyon
yoktur.

## 2. Uygulamalar ve kullanıcılar

| Uygulama | Kullanıcı | Ana görev |
|---|---|---|
| **EcoPoint** | Öğrenci | Profilini oluşturur, görevliye öğrenci QR'ını gösterir, makbuz QR'ını okutup puan alır, puanını ödüle harcar. |
| **EcoCollect** | Görevli | Görevli profilini oluşturur, öğrenci QR'ını tarar, teslimatı tartıp kaydeder, makbuz QR'ını gösterir ve raporları inceler. |

## 3. Baştan sona QR ve puan akışı

1. Öğrenci EcoPoint'te adını, okulunu, sınıfını ve isteğe bağlı öğrenci
   numarasını girerek cihazda profil oluşturur.
2. EcoPoint profilindeki öğrenci QR'ı öğrenci kimliği, ad ve sınıf bilgisini
   taşır. Görevli bu QR'ı EcoCollect'in **Teslimat** bölümünde tarar.
3. EcoCollect öğrenci bilgilerini doğrulama kartında gösterir. Görevli atık
   türünü seçer ve kilogramı girer. Puan önizlemesi canlı hesaplanır.
4. **Kaydet ve Makbuz QR Göster** seçilince kayıt önce EcoCollect cihazındaki
   Hive veritabanına yazılır. Ardından aynı teslimat için makbuz QR'ı ekranda
   gösterilir.
5. Öğrenci EcoPoint'te **QR Tara** ile makbuz QR'ını tarar, teslimat özetini
   kontrol eder ve **Puanları Hesabıma Ekle** ile onaylar.
6. Makbuzun `studentId` değeri etkin öğrenci profiliyle karşılaştırılır.
   Başka öğrenciye ait makbuz reddedilir. Daha önce işlenmiş `transactionId`
   tekrar puanlanmaz.
7. Puan, teslimat geçmişi, bildirimler ve varsa yeni rozetler EcoPoint'te
   güncellenir. Öğrenci puanlarını **Ödül Mağazası**nda harcayabilir.

### QR veri biçimleri

Her iki uygulamadaki QR kod çözücü/üretici aynı sürümlü JSON biçimini kullanır.
Şu an desteklenen sürüm `1`'dir.

Öğrenci kimlik QR'ı:

```json
{
  "version": 1,
  "type": "student",
  "studentId": "uuid",
  "name": "Öğrenci Adı",
  "className": "5-A"
}
```

Teslimat makbuzu QR'ı:

```json
{
  "version": 1,
  "type": "collection_receipt",
  "transactionId": "uuid",
  "studentId": "uuid",
  "materialType": "plastic",
  "weightGrams": 2600,
  "points": 260,
  "createdAt": "2026-10-23T12:00:00.000Z"
}
```

`weightGrams` tam sayı gram, `points` tam sayı puan olarak taşınır. QR
çözücü boş/bozuk JSON'u, bilinmeyen tür ve sürümü, eksik kimlikleri,
desteklenmeyen atık türünü, negatif değerleri ve 5000 karakterden uzun
içeriği reddeder.

## 4. Atık türleri ve puan kuralları

İki uygulamada QR uyumluluğu için atık türü kimlikleri aynıdır:

| Kimlik | Ekran adı | EcoCollect varsayılan puanı |
|---|---|---:|
| `plastic` | Plastik | 100 puan/kg |
| `paper` | Kâğıt | 80 puan/kg |
| `cardboard` | Karton | 60 puan/kg |
| `metal` | Metal | 120 puan/kg |
| `glass` | Cam | 50 puan/kg |

EcoCollect Ayarlar bölümünden puan/kg oranı değiştirilebilir ve atık türü
etkinleştirilip devre dışı bırakılabilir. Değişiklikler sonraki teslimatlara
uygulanır; daha önce kaydedilmiş puanlar geriye dönük değiştirilmez.

Hesaplama:

```text
puan = yuvarla(gram × puan_oranı / 1000)
```

Örnek: 2600 gram plastik × 100 puan/kg = 260 puan. Ağırlık giriş aralığı
kaynak sabitlerinde 10 gram ile 100 kilogram arasındadır. Ağırlık geçersiz,
aralık dışında, atık türü seçilmemiş veya devre dışı ise teslimat
kaydedilmez.

EcoPoint'te haftalık hedef 5 kg'dır. Kümülatif ağırlık seviyeleri şöyledir:

| Seviye | Başlangıç eşiği |
|---|---:|
| Fidan | 0 kg |
| Yaprak | 5 kg |
| Sürgün | 15 kg |
| Ağaç | 30 kg |
| Orman | 50 kg |
| Yaşam Bahçesi | 75 kg |
| Dünya Kahramanı | 100 kg |

Karbon tasarrufu göstergesi gerçek ölçüm değil, tahmindir. Uygulamalarda
kullanılan katsayılar kg atık başına kg CO₂ olarak: plastik 1.5, kâğıt 1.1,
karton 0.9, metal 2.5, cam 0.6.

## 5. Ekranlar — EcoPoint (öğrenci)

Alt menü: **Ana Sayfa · Puanlar · QR Tara · Mağaza · Profil**. QR Tara,
diğer sekmelerin ortasında ayrı ve belirgin bir aksiyondur.

| Ekran / rota | İçerik ve davranış |
|---|---|
| **Açılış** `/` | EcoPoint logosu, sloganı ve açılış görseli animasyonla gösterilir. Profil varsa Ana Sayfa'ya, yoksa Profil Oluştur'a yönlendirir. |
| **Profilini Oluştur** `/onboarding` | Avatar seçimi; ad-soyad, okul, sınıf ve isteğe bağlı öğrenci numarası alanları. Ad en az 3 karakter; okul ve sınıf zorunludur. Profil yalnızca cihazda tutulur. |
| **Ana Sayfa** `/home` | Zamana göre selamlama; toplam puan kartı; toplam ve haftalık atık, tahmini karbon istatistikleri; seviye ve ilerleme çubuğu; 5 kg haftalık hedef; QR tarama çağrısı; hızlı erişimler ve son işlemler. Aşağı çekerek yenilenebilir. |
| **Puan Geçmişi** `/points` | Kazanılan puan ve ödül harcama hareketleri tarih sırasıyla gösterilir. Bir harekete dokunulduğunda işlem ID'si, tarih ve makbuz bulunuyorsa atık türü/ağırlığı gibi detaylar açılır. |
| **QR Tara** `/scan` | Kamera, fener ve tarama çerçevesiyle yalnızca `collection_receipt` makbuzunu okur. Geçersiz QR için hata/uyarı gösterir ve yeniden tarama olanağı verir. Kamera izni yoksa açıklamalı kamera hata durumu görünür. |
| **AI Kamera** `/ai-camera` | Ana Sayfa'daki AI Kamera kartından açılır. Canlı kamera önizlemesinde atığın fotoğrafı çekilir; AI fotoğraftaki nesneleri adlarıyla listeler, mümkünse fotoğraf üzerinde tıklanabilir kutularla işaretler ve her nesne için doğada yok olma süresi (yıl/ay) ile çevresel zarar puanını (1–10), zarar açıklamasını ve öneriyi gösterir. Sağlayıcı (Gemini varsayılan / OpenAI) ve API anahtarı ekranın sağ üstündeki anahtar simgesinden veya "API Anahtarı Ekle" bağlantısından girilir; anahtar yalnızca cihazda saklanır. Anahtar yoksa ağ isteği yapılmaz, kullanıcı ayarlara yönlendirilir. Analiz başarısız olursa hata türüne göre (eksik/geçersiz anahtar, kota, internet, sunucu, yanıt) mesaj ve tekrar deneme/ayar kısayolu gösterilir. Sonuçlar bilgilendirme amaçlı tahmindir. |
| **Atık Teslimini Onayla** `/receipt-confirm` | Atık türü, ağırlık, kazanılacak puan, tarih ve işlem numarasını gösterir. Daha önce işlenmiş makbuz ikinci kez eklenmez. Yeni makbuzda öğrenci kimliği ve tekilleştirme kontrollerinden sonra puan eklenir. |
| **Teslimat Başarısı** `/receipt-success` | Animasyonla başarı, kazanılan puan ve teslimat özeti gösterilir. Yeni rozet kazanıldıysa ayrıca listelenir. Ana Sayfa'ya dönüş sağlar. |
| **Ödül Mağazası** `/store` | Bakiye ve ödül kataloğu kartları. Ödüle dokununca fiyat, bakiye, stok ve satın alınabilirlik onayı gösterilir. Başarılı alımda puan düşer ve stok azalır; yetersiz bakiye, tükenmiş stok veya satış dışı ürün satın alınamaz. |
| **Profil** `/profile` | Avatar ve öğrenci bilgileri, öğrenci kimlik QR önizlemesi, toplam puan ve atık özeti, kazanılan rozetler, profil düzenleme, bildirimlere geçiş ve yerel veriyi sıfırlama. |
| **Öğrenci QR'ım** `/profile/student-qr` | Görevlinin tarayabilmesi için parlak arka planda büyük QR, ad, sınıf ve öğrenci kimliği gösterir. |
| **Profili Düzenle** `/profile/edit` | Profil oluşturmayla aynı form, mevcut değerlerle açılır. Kaydedince profil ekranına döner. |
| **Başarılarım** `/profile/achievements` | Tüm rozetler listelenir. Kilitli rozetler soluk/gri, kazanılmışlar renkli gösterilir; kazanılma tarihi varsa yazılır. |
| **Bildirimler** `/notifications` | Puan, ödül ve rozet bildirimleri tarihleriyle listelenir. Ekran açılırken bildirimler okundu olarak işaretlenir. |
| **Eksik rota verisi** | Makbuz/başarı/QR gibi ek parametre isteyen rota beklenen veri olmadan açılırsa, kullanıcıya ana ekrandan ilgili işlemi tekrar etmesini söyleyen güvenli hata görünümü açılır. |

Varsayılan ödül kataloğu cihaz ilk kurulduğunda şu ürünlerle hazırlanır:

| Ödül | Fiyat | İlk stok |
|---|---:|---:|
| Defter | 250 | 12 |
| Kalem Seti | 300 | 15 |
| Geri Dönüşümlü Klasör | 150 | 20 |
| Boya Kalemleri | 450 | 10 |
| Kitap | 600 | 8 |
| Matara | 1000 | 6 |
| Dünya Kahramanı Rozeti | 800 | 25 |
| Sırt Çantası | 1500 | 4 |

Rozet kataloğu: İlk Teslimat, 5 kg Geri Dönüşüm, 25 kg Geri Dönüşüm,
10 Teslimat, Plastik Kahramanı (5 kg plastik), Kâğıt Koruyucusu (5 kg kâğıt),
Metal Ustası (3 kg metal) ve Cam Dostu (3 kg cam).

## 6. Ekranlar — EcoCollect (görevli)

Alt menü: **Ana Sayfa · Teslimat · Geçmiş · Raporlar · Ayarlar**.
Görevli profili yoksa uygulama ana menü sayfalarına geçişi onboarding'e
yönlendirir.

| Ekran / rota | İçerik ve davranış |
|---|---|
| **Açılış** `/` | EcoCollect adı, sloganı ve kamyon simgesi mavi gradyan üzerinde gösterilir. Görevli profili varsa Ana Sayfa'ya, yoksa Görevli Profili Oluştur'a geçer. |
| **Görevli Profili Oluştur** `/onboarding` | Görevli ad-soyadı ve toplama noktası alınır. İsim en az 2 karakter, iki alan da zorunludur. Profilin cihazda saklanacağı açıklanır. |
| **Ana Sayfa** `/home` | Görevliye saate uygun selamlama ve toplama noktası; bugünün ağırlık/puanı; haftalık ağırlık/teslimat sayısı; Yeni Teslimat kısayolu ve son kayıtlar gösterilir. |
| **Öğrenci QR Okut** `/collect` | Kamerayla sadece `student` türündeki QR kodu tarar. Öğrenci QR'ı doğrulanınca Tartım ekranına gider; yanlış/bozuk QR için hata bildirimi verir. Kamera rotadan ayrılınca durdurulur, ekrana dönünce yeniden başlatılır. |
| **Tartım** `/collect/weigh` | Doğrulanan öğrencinin adı, sınıfı ve ID'si gösterilir. Etkin atık türü seçilir; sayısal tuş takımıyla kg girilir; puan anlık hesaplanır. Kaydetme sonrası kayıt oluşturulur ve makbuz ekranı açılır. |
| **Teslimat Tamamlandı / Makbuz QR** `/collect/result` | Kazanılacak puanı, malzeme/ağırlığı, makbuz QR'ını ve işlem kimliğini gösterir. İşlem numarası kopyalanabilir. Yeni teslimat veya Ana Sayfa'ya dönülebilir. |
| **Geçmiş** `/history` | Teslimatları öğrenci adı/ID araması, bugün/son 7 gün/tümü ve atık türü filtreleriyle listeler. Gün başına toplam ağırlık ve her kayıtta öğrenci, sınıf, puan, tür, ağırlık ve tarih gösterilir. |
| **Raporlar** `/reports` | Toplam teslimat, ağırlık, dağıtılan puan ve tahmini CO₂ kartları; haftanın günlerine göre ağırlık sütun grafiği ve atık türü dağılım pasta grafiği sunar. Boş veri durumunda dağılım için “Veri yok” yazısı gösterilir. |
| **Ayarlar** `/profile` | Görevli profilini görüntüleme/düzenleme; açık/sistem/koyu tema; atık türü başına puan/kg ve etkinlik anahtarı; oranları varsayılana döndürme; JSON yedeği dışa/içe aktarma; tüm yerel verileri sıfırlama. |
| **Profil düzenleme penceresi** | Ayarlar içinden görevli adı ve toplama noktası düzenlenir. |
| **Yedek içe aktarma penceresi** | JSON içeriği yapıştırılır. Uygun kayıtlar mevcut veriye birleştirilir; bozuk JSON veya şema desteklenmiyorsa hata bildirimi verilir. |
| **Veri sıfırlama onayı** | Geri alınamayan silme için onay ister; onaylanırsa kayıtlar/profil/oranlar silinir, oranlar yeniden varsayılana ayarlanır ve onboarding açılır. |
| **Eksik rota verisi** | Öğrenci QR payload'u olmayan tartım veya makbuz payload'u olmayan sonuç rotası, işlem tekrarının ana akıştan yapılmasını söyleyen hata görünümünü açar. |

JSON yedeği EcoCollect kayıtlarını ve puan oranlarını içerir. Yedek şema
sürümü `1`'dir; dosya adı `ecocollect_backup_` önekiyle oluşturulur.
Varsayılan içe aktarma birleştirme yapar; `replace` seçeneği kullanılırsa
kayıt listesi değiştirilir.

## 7. Renk sistemi ve görsel dil

Renk değerleri Flutter `Color(0xFFRRGGBB)` biçimindedir. Her iki uygulama
Material 3 açık tema kullanır; ana zeminleri, vurgu renkleri ve metin renkleri
birbirinden ayrılarak rollerine göre seçilmiştir.

### EcoPoint — yeşil/doğa teması

| Token | HEX | Kullanım |
|---|---|---|
| `primary` | `#0E9F6E` | Ana yeşil; ana butonlar, puan ve ilerleme vurguları. |
| `primaryDark` | `#0B8A5F` | Koyu yeşil; başlık, seçili gezinme ve ikonlar. |
| `accent` | `#22C55E` | Canlı yeşil; başarı, kazanım ve ilerleme göstergeleri. |
| `tealAccent` | `#38B2F6` | Turkuaz/mavi yardımcı vurgu token'ı. |
| `background` | `#F0FCFD` | Çok açık, hafif soğuk tonlu sayfa zemini. |
| `card` | `#FFFFFF` | Kart ve yüzey zemini. |
| `textDark` | `#14332B` | Ana koyu yeşil metin. |
| `textMuted` | `#6B8C82` | İkincil/açıklama metni. |
| `warning` | `#F59E0B` | Uyarı rengi. |
| `error` | `#DC2626` | Hata ve yıkıcı işlem rengi. |
| `heartGreen` | `#DCFCE7` | Açık yeşil rozet, ikon, seçili durum ve kart içi zemin. |

Ek ekran renkleri: başarı/ açılış gradyanı `#DCFCE7 → #F0FCFD`; form
kenarlığı `#D7EFE6`; ilerleme arka planı `#E4F6EE`; istatistik kartındaki
karbon vurgusu `#DBEAFE`; kilitli rozet zemini `#E5E7EB`; harcama/uyarı
zemini `#FFF7E6` ve koyu amber metin/ikon `#B45309`; ödül bildirimi zemini
`#FFF1F2` ve koyu pembe `#BE123C`. Rozet bildirimi kenarlığı `#F59E0B`,
koyu yazısı `#7C2D12` olur. Öğrenci QR'ı beyaz zemin üzerinde açık yeşil
çerçeveyle çizilir.

### EcoCollect — mavi/güven teması

| Token | HEX | Kullanım |
|---|---|---|
| `primary` | `#38B2F6` | Ana mavi; buton, seçili durum ve grafik. |
| `primaryDark` | `#1C7DD6` | Koyu mavi; başlıklar ve ikonlar. |
| `accent` | `#22C55E` | Yeşil; başarı ve puan kazanımı. |
| `background` | `#F0F9FF` | Çok açık mavi sayfa zemini. |
| `card` | `#FFFFFF` | Kart yüzeyi. |
| `textDark` | `#16324F` | Ana metin. |
| `textMuted` | `#6C8AA3` | İkincil metin. |
| `warning` | `#F59E0B` | Uyarı ve puan simgesi. |
| `error` | `#DC2626` | Hata ve yıkıcı işlem rengi. |

Ek ekran renkleri: açılış/onboarding gradyanı `#7FDBFF → #1C7DD6` ve
`#7FDBFF → #F0F9FF`; başarı metni açık tonu `#E3F0FA`; seçili sekme/malzeme
zemini `#DFF3FE`; form çizgisi `#D3E8F6`; kart/QR kenarlığı `#D9ECF9`,
QR iç çerçevesi `#E2EEF6`; hata tuşu zemini `#FFE4E6`, simgesi `#B91C1C`.
Koyu tema tanımlı: sayfa zemini `#07192A`, yüzey/kart `#102A43`, açık metin
`#E3F0FA`; ana mavi ve yeşil vurgu korunur. Sistem teması seçilirse cihaz
tercihi kullanılır.

### Atık türü renkleri ve ortak bileşenler

EcoCollect grafiklerinde ve kayıt simgelerinde atık türleri sırasıyla
standart Flutter renk aileleriyle gösterilir: plastik mavi (`Colors.blue`),
kâğıt turuncu (`Colors.orange`), karton kahverengi (`Colors.brown`), metal
gri (`Colors.grey`), cam turkuaz (`Colors.teal`). Bu renkler tema
token'larından bağımsızdır.

EcoPoint ortak kartları beyaz, yaklaşık 20 px yuvarlatılmış köşeli ve hafif
gölgeli; EcoCollect kartları beyaz, yaklaşık 18 px yuvarlatılmış ve ince açık
mavi kenarlıklıdır. EcoPoint puan bakiyesi kartı `#0E9F6E → #22C55E`
gradyanlıdır. Her iki uygulamada birincil butonlar beyaz yazılı, yuvarlatılmış
ve marka rengindedir. QR kodları taranabilirlik için beyaz zeminde siyah/beyaz
kontrastla gösterilir.

## 8. Veri modeli ve saklama

### EcoPoint yerel verileri

- Öğrenci profili: profil ID'si, ad-soyad, okul, sınıf, öğrenci numarası ve
  avatar.
- Teslimat makbuzları: işlem ID'si, öğrenci ID'si, atık türü, gram, puan,
  oluşturulma ve EcoPoint'e aktarılma tarihleri.
- Puan hareketleri: kazanım/harcama, puan miktarı, açıklama, zaman ve kaynak
  işlem ID'si.
- Ödüller ve siparişler: ürün, fiyat, stok, sipariş zamanı ve harcanan puan.
- Başarımlar ve uygulama içi bildirimler.

### EcoCollect yerel verileri

- Görevli profili: ad-soyad ve toplama noktası.
- Teslimat kayıtları: öğrenci kimliği/adı/sınıfı, atık türü, gram, puan,
  görevli ID'si, işlem ID'si ve zaman.
- Atık türü oranları ve etkin/devre dışı durumu.
- Tema seçimi SharedPreferences'ta tutulur; kayıtlar ve oranlar Hive'dadır.

EcoPoint profil ekranındaki **Yerel Verileri Sıfırla** öğrenci cihazındaki
profil, puanlar, makbuzlar, rozetler, bildirimler, ödül ve sipariş verilerini
siler. EcoCollect Ayarlar'daki sıfırlama görevli profilini ve teslimat
kayıtlarını siler, varsayılan oranları tekrar hazırlar. Bu işlemler cihazlar
arasında diğer uygulamanın verisini silmez.

## 9. Mimari ve geliştirici notları

Her uygulama ayrı bir Flutter paketi ve ayrı `lib/` ağacıdır. Ekran rotaları
`go_router`; ekran durumları ağırlıklı olarak `flutter_bloc`/Cubit; yerel
kayıtlar Hive; QR kamera taraması `mobile_scanner`; QR çizimi `qr_flutter`
ile yapılır. EcoPoint ayrıca AI Kamera fotoğrafı için `camera`, Gemini/OpenAI
istekleri için `http` kullanır; AI sağlayıcı soyutlaması `lib/core/ai/`
altındadır ve API anahtarı sabitleri `lib/core/config/ai_config.dart`
dosyasındadır (varsayılan olarak boş; anahtar uygulama içinden de girilebilir).
EcoCollect ayrıca rapor grafiklerinde `fl_chart`, tarih formatlamada `intl`,
bağımlılık yönetiminde `get_it` kullanır.

Genel katmanlar:

- `lib/app/`: rota/yönlendirme.
- `lib/core/`: tema, sabitler, bağımlılık kurulumu, ortak QR biçimi ve puan
  kuralı.
- `lib/data/`: modeller, Hive veri kaynağı ve repository'ler.
- `lib/domain/`: teslimat, makbuz/ödül işlemleri ve rapor iş kuralları.
- `lib/presentation/`: ekranlar, ortak widget'lar ve ekran durum yöneticileri.
- `assets/images/`: logo, atık türü ve arayüz görselleri.

İki uygulamadaki `MaterialType`, `QrPayload`, `QrCodec` ve `PointsRule`
uyumlu tutulmalıdır. Bir tarafın QR alanları veya malzeme ID'leri
değiştirilirse diğer uygulamanın okuyucusu da güncellenmelidir.

## 10. Güvenlik ve ürün sınırları

Bu sürüm yerel kullanım için MVP'dir; merkezi kullanıcı doğrulaması veya
sunucu tarafı makbuz doğrulaması yoktur. Makbuz QR'ı dijital olarak
imzalanmadığından kopyalanabilir/kurcalanabilir. EcoCollect görevli profili
yerel kimlik bilgisidir, parola doğrulaması değildir. Uygulamaların farklı
cihazlardaki kayıtları otomatik olarak senkronize olmaz. AI Kamera yalnızca
kullanıcı kendi API anahtarını girdiğinde fotoğrafı Gemini/OpenAI servisine
gönderir; anahtar cihazdaki `SharedPreferences`'ta saklandığından üretimde
güvenli depolama (ör. keystore) ve anahtarın istemciye gömülmemesi önerilir.
Gerçek üretim
kullanımında merkezi kimlik doğrulama, imzalı/HMAC doğrulamalı makbuzlar,
sunucu tarafı tekilleştirme ve yedekleme politikası değerlendirilmelidir.

## 11. Kurulum ve test

Gereksinimler: Flutter ve Android SDK. Her uygulama kendi klasöründe
çalıştırılır:

```powershell
cd ecopoint
flutter pub get
flutter run
flutter test

cd ..\ecocollect
flutter pub get
flutter run
flutter test
```

Test kapsamı QR biçimi/validasyonu, puan hesabı ve sınırları, tekrar makbuz,
yanlış öğrenci, yerel repository/veri kalıcılığı, ödül satın alımı, AI Kamera
(JSON ayrıştırma, Gemini/OpenAI istek ve hata eşleme, ayar deposu, cubit,
sonuç ekranı, süre biçimlendirme) ve EcoCollect yedek/teslimat kurallarını içerir. Çalışma alanının kök
`README.md` dosyasında test sayıları ayrıca belirtilmiştir; bu sayılar test
dosyaları değiştikçe güncellenmelidir.
