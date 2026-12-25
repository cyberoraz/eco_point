import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Uygulama dilleri: Türkmence, Rusça, İngilizce.
enum AppLanguage { tk, ru, en }

extension AppLanguageX on AppLanguage {
  String get nativeName => switch (this) {
    AppLanguage.tk => 'Türkmençe',
    AppLanguage.ru => 'Русский',
    AppLanguage.en => 'English',
  };

  String get shortCode => switch (this) {
    AppLanguage.tk => 'TK',
    AppLanguage.ru => 'RU',
    AppLanguage.en => 'EN',
  };
}

const String _prefsKey = 'app_language';

/// Seçili dil. Değiştiğinde MaterialApp yeniden kurulur.
final ValueNotifier<AppLanguage> appLanguage = ValueNotifier<AppLanguage>(
  AppLanguage.tk,
);

Future<void> initAppLanguage() async {
  final prefs = await SharedPreferences.getInstance();
  final code = prefs.getString(_prefsKey);
  appLanguage.value = AppLanguage.values.firstWhere(
    (l) => l.name == code,
    orElse: () => AppLanguage.tk,
  );
}

Future<void> setAppLanguage(AppLanguage language) async {
  appLanguage.value = language;
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_prefsKey, language.name);
}

const Map<String, Map<String, String>> _strings = {
  'Ad Soyad': {
    'tk': 'Ady we familiýasy',
    'ru': 'Имя и фамилия',
    'en': 'Full name',
  },
  'Ana Sayfa': {'tk': 'Baş sahypa', 'ru': 'Главная', 'en': 'Home'},
  'Ana Sayfaya Dön': {
    'tk': 'Baş sahypa dolan',
    'ru': 'На главную',
    'en': 'Back to Home',
  },
  'Ayarlar': {'tk': 'Sazlamalar', 'ru': 'Настройки', 'en': 'Settings'},
  'Bilinmeyen atık türü': {
    'tk': 'Näbelli galyndy görnüşi',
    'ru': 'Неизвестный тип отходов',
    'en': 'Unknown waste type',
  },
  'Bilinmeyen QR sürümü (v{sürüm}).': {
    'tk': 'Näbelli QR wersiýasy (v{sürüm}).',
    'ru': 'Неизвестная версия QR (v{sürüm}).',
    'en': 'Unknown QR version (v{sürüm}).',
  },
  'Bu Hafta': {'tk': 'Şu hepde', 'ru': 'За неделю', 'en': 'This Week'},
  'Bu sayfa doğrudan açılırken beklenen veri eksik. Lütfen ana ekrandan ilgili aksiyonu tekrar dene.':
      {
        'tk': 'Bu sahypa göni açylanda zerur maglumatlar ýetmezçilik edýär. Haýyş, baş sahypadan degişli amaly gaýtala.',
        'ru': 'Этот экран открыт напрямую, но нужные данные отсутствуют. Пожалуйста, повторите действие с главного экрана.',
        'en': 'This page was opened directly with missing data. Please repeat the action from the home screen.',
      },
  'Cam': {'tk': 'Aýna', 'ru': 'Стекло', 'en': 'Glass'},
  'Desteklenmeyen atık türü: {ham tür}.': {
    'tk': 'Goldanylmaýan galyndy görnüşi: {ham tür}.',
    'ru': 'Неподдерживаемый тип отходов: {ham tür}.',
    'en': 'Unsupported waste type: {ham tür}.',
  },
  'Desteklenmeyen QR türü: {tür}.': {
    'tk': 'Goldanylmaýan QR görnüşi: {tür}.',
    'ru': 'Неподдерживаемый тип QR: {tür}.',
    'en': 'Unsupported QR type: {tür}.',
  },
  'Karbon tasarrufu değeri varsayımsal katsayılarla yapılan tahmindir.': {
    'tk': 'Uglerod tygşytlamasynyň bahasy çaklama koeffisiýentleri esasynda hasaplanýar.',
    'ru': 'Значение экономии углерода — это оценка по условным коэффициентам.',
    'en': 'Carbon savings value is an estimate based on assumed coefficients.',
  },
  'Karton': {'tk': 'Karton', 'ru': 'Картон', 'en': 'Cardboard'},
  'Kaydet': {'tk': 'Ýatda sakla', 'ru': 'Сохранить', 'en': 'Save'},
  'Kâğıt': {'tk': 'Kagyz', 'ru': 'Бумага', 'en': 'Paper'},
  'Merhaba, {ad}! 👋': {
    'tk': 'Salam, {ad}! 👋',
    'ru': 'Привет, {ad}! 👋',
    'en': 'Hello, {ad}! 👋',
  },
  'Metal': {'tk': 'Metal', 'ru': 'Металл', 'en': 'Metal'},
  'Plastik': {'tk': 'Plastmassa', 'ru': 'Пластик', 'en': 'Plastic'},
  'QR içeriği çok uzun.': {
    'tk': 'QR koduň mazmuny aşa uzyn.',
    'ru': 'Содержимое QR слишком длинное.',
    'en': 'QR content is too long.',
  },
  'QR kodu bozuk veya tanınamadı.': {
    'tk': 'QR kod zaýalanan ýa-da tanalmady.',
    'ru': 'QR-код повреждён или не распознан.',
    'en': 'QR code is corrupted or unrecognized.',
  },
  'QR kodu bozuk: {field} alanı boş olamaz.': {
    'tk': 'QR kod zaýalanan: {field} meýdany boş bolup bilmez.',
    'ru': 'Повреждённый QR-код: поле {field} не может быть пустым.',
    'en': 'Corrupted QR code: {field} cannot be empty.',
  },
  'QR kodu bozuk: {field} alanı geçersiz.': {
    'tk': 'QR kod zaýalanan: {field} meýdany nädogry.',
    'ru': 'Повреждённый QR-код: поле {field} недействительно.',
    'en': 'Corrupted QR code: {field} is invalid.',
  },
  'QR kodu bozuk: {field} alanı çok uzun.': {
    'tk': 'QR kod zaýalanan: {field} meýdany aşa uzyn.',
    'ru': 'Повреждённый QR-код: поле {field} слишком длинное.',
    'en': 'Corrupted QR code: {field} is too long.',
  },
  'QR kodu bozuk: {field} sıfır veya negatif olamaz.': {
    'tk': 'QR kod zaýalanan: {field} nola deň ýa-da otrisatel bolup bilmez.',
    'ru': 'Повреждённый QR-код: поле {field} не может быть нулевым или отрицательным.',
    'en': 'Corrupted QR code: {field} cannot be zero or negative.',
  },
  'QR kodu bozuk: {field} tam sayı olmalı.': {
    'tk': 'QR kod zaýalanan: {field} bitin san bolmaly.',
    'ru': 'Повреждённый QR-код: поле {field} должно быть целым числом.',
    'en': 'Corrupted QR code: {field} must be an integer.',
  },
  'QR kodu bozuk: createdAt alanı geçersiz.': {
    'tk': 'QR kod zaýalanan: createdAt meýdany nädogry.',
    'ru': 'Повреждённый QR-код: поле createdAt недействительно.',
    'en': 'Corrupted QR code: createdAt is invalid.',
  },
  'QR kodu bozuk: points negatif olamaz.': {
    'tk': 'QR kod zaýalanan: points otrisatel bolup bilmez.',
    'ru': 'Повреждённый QR-код: points не может быть отрицательным.',
    'en': 'Corrupted QR code: points cannot be negative.',
  },
  'QR kodu bozuk: pointsPerKg geçersiz.': {
    'tk': 'QR kod zaýalanan: pointsPerKg nädogry.',
    'ru': 'Повреждённый QR-код: pointsPerKg недействительно.',
    'en': 'Corrupted QR code: pointsPerKg is invalid.',
  },
  'QR kodu bozuk: version alanı geçersiz.': {
    'tk': 'QR kod zaýalanan: version meýdany nädogry.',
    'ru': 'Повреждённый QR-код: поле version недействительно.',
    'en': 'Corrupted QR code: version is invalid.',
  },
  'QR kodu boş.': {
    'tk': 'QR kod boş.',
    'ru': 'QR-код пуст.',
    'en': 'QR code is empty.',
  },
  'Tamam': {'tk': 'Bolýar', 'ru': 'ОК', 'en': 'OK'},
  'Tarih': {'tk': 'Sene', 'ru': 'Дата', 'en': 'Date'},
  'Teslimat Başarılı!': {
    'tk': 'Tabşyryş üstünlikli tamamlandy!',
    'ru': 'Доставка успешна!',
    'en': 'Delivery successful!',
  },
  'Tümünü Gör →': {
    'tk': 'Hemmesini gör →',
    'ru': 'Смотреть все →',
    'en': 'See all →',
  },
  'Vazgeç': {'tk': 'Ýatyr', 'ru': 'Отмена', 'en': 'Cancel'},
  '{puan} puan': {
    'tk': '{puan} bal',
    'ru': '{puan} баллов',
    'en': '{puan} points',
  },
  '%100 geri dönüştürülmüş karton klasör': {
    'tk': '%100 gaýtadan işlenen kartondan bukja',
    'ru': 'Папка из 100% переработанного картона',
    'en': '100% recycled cardboard folder',
  },
  '10 Teslimat': {
    'tk': '10 gezek tabşyryş',
    'ru': '10 доставок',
    'en': '10 Deliveries',
  },
  '10 teslimat tamamlayarak deneyim kazandın.': {
    'tk': '10 gezek galyndy tabşyryp, tejribe topladyň.',
    'ru': 'Вы завершили 10 доставок и получили опыт.',
    'en': 'You completed 10 deliveries and gained experience.',
  },
  '12 renk kalem seti': {
    'tk': '12 reňkli galam toplumy',
    'ru': 'Набор из 12 цветных карандашей',
    'en': '12-color pencil set',
  },
  '24 renk boya kalemi': {
    'tk': '24 reňkli surat galamlary',
    'ru': '24 цветных карандаша',
    'en': '24-color colored pencils',
  },
  '25 kg Geri Dönüşüm': {
    'tk': '25 kg gaýtadan işlemek',
    'ru': '25 кг переработки',
    'en': '25 kg Recycled',
  },
  '3 kilogramdan fazla cam teslim ettin.': {
    'tk': '3 kilogramdan köp aýna tabşyrdyň.',
    'ru': 'Вы сдали более 3 килограммов стекла.',
    'en': 'You delivered over 3 kilograms of glass.',
  },
  '3 kilogramdan fazla metal teslim ettin.': {
    'tk': '3 kilogramdan köp metal tabşyrdyň.',
    'ru': 'Вы сдали более 3 килограммов металла.',
    'en': 'You delivered over 3 kilograms of metal.',
  },
  '5 kg Geri Dönüşüm': {
    'tk': '5 kg gaýtadan işlemek',
    'ru': '5 кг переработки',
    'en': '5 kg Recycled',
  },
  '5 kilogramdan fazla kâğıt teslim ettin.': {
    'tk': '5 kilogramdan köp kagyz tabşyrdyň.',
    'ru': 'Вы сдали более 5 килограммов бумаги.',
    'en': 'You delivered over 5 kilograms of paper.',
  },
  '5 kilogramdan fazla plastik teslim ettin.': {
    'tk': '5 kilogramdan köp plastmassa tabşyrdyň.',
    'ru': 'Вы сдали более 5 килограммов пластика.',
    'en': 'You delivered over 5 kilograms of plastic.',
  },
  '60 yaprak çizgili defter': {
    'tk': '60 sahypaly çyzykly depder',
    'ru': 'Тетрадь в линейку на 60 листов',
    'en': '60-page lined notebook',
  },
  'Atık teslim ederek ilk puanını kazan!': {
    'tk': 'Galyndy tabşyryp, ilkinji balyňy gazan!',
    'ru': 'Сдайте отходы и заработайте первые баллы!',
    'en': 'Deliver waste and earn your first points!',
  },
  'Atık Teslimini Onayla': {
    'tk': 'Galyndy tabşyrylyşyny tassykla',
    'ru': 'Подтвердить доставку отходов',
    'en': 'Confirm Waste Delivery',
  },
  'Atık Türü': {
    'tk': 'Galyndynyň görnüşi',
    'ru': 'Тип отходов',
    'en': 'Waste Type',
  },
  'Avatarını seç': {
    'tk': 'Awataryňy saýla',
    'ru': 'Выберите аватар',
    'en': 'Choose your avatar',
  },
  'Açıklama': {'tk': 'Düşündiriş', 'ru': 'Описание', 'en': 'Description'},
  'Ağaç': {'tk': 'Agaç', 'ru': 'Дерево', 'en': 'Tree'},
  'Ağırlık': {'tk': 'Agram', 'ru': 'Вес', 'en': 'Weight'},
  'Bakiye: {puan} puan': {
    'tk': 'Bal hasaby: {puan} bal',
    'ru': 'Баланс: {puan} баллов',
    'en': 'Balance: {puan} points',
  },
  'Başarılarım': {
    'tk': 'Üstünliklerim',
    'ru': 'Достижения',
    'en': 'My Achievements',
  },
  'Başlayalım!': {'tk': 'Başlaly!', 'ru': 'Начнём!', 'en': 'Let\'s start!'},
  'Bildirim yok': {
    'tk': 'Bildiriş ýok',
    'ru': 'Уведомлений нет',
    'en': 'No notifications',
  },
  'Bildirimler': {
    'tk': 'Bildirişler',
    'ru': 'Уведомления',
    'en': 'Notifications',
  },
  'Boya Kalemleri': {
    'tk': 'Surat galamlary',
    'ru': 'Цветные карандаши',
    'en': 'Colored Pencils',
  },
  'Bu işlem daha önce hesabına eklendi. Puan ikinci kez eklenmez.': {
    'tk': 'Bu amal öň hasabyňa goşuldy. Bal ikinji gezek goşulmaz.',
    'ru': 'Эта операция уже была добавлена на ваш счёт. Баллы не начисляются повторно.',
    'en': 'This transaction was already added to your account. Points are not added twice.',
  },
  'Bu işlem daha önce puanlandı. Puanlar tekrar eklenmez.': {
    'tk': 'Bu amal üçin öň bal berildi. Ballar gaýtadan goşulmaz.',
    'ru': 'За эту операцию баллы уже начислены. Повторно они не начисляются.',
    'en': 'Points were already awarded for this transaction. They are not added again.',
  },
  'Bu QR kod öğrenci kartı gibi görünüyor. Görevli uygulamasındaki teslimat sonucu QR kodunu okutmalısın.':
      {
        'tk': 'Bu QR kod okuwçy kartyna meňzeýär. Jogapkär işgäriň programmasyndaky tabşyryş netijesiniň QR koduny okatmaly.',
        'ru': 'Этот QR-код похож на карточку ученика. Нужно отсканировать QR-код результата доставки в приложении сотрудника.',
        'en': 'This QR code looks like a student card. You should scan the delivery result QR code in the staff app.',
      },
  'Bu QR makbuzu geçersiz veya tutarsız; puanlar eklenmedi.': {
    'tk': 'Bu QR tassyknama nädogry ýa-da maglumatlary gabat gelmeýär; ballar goşulmady.',
    'ru': 'Этот QR-чек недействителен или данные не совпадают; баллы не начислены.',
    'en': 'This QR receipt is invalid or inconsistent; points were not added.',
  },
  'Bu teslimat sana ait değil; hesabına eklenmedi.': {
    'tk': 'Bu tabşyryş saňa degişli däl; hasabyňa goşulmady.',
    'ru': 'Эта доставка вам не принадлежит; баллы не начислены.',
    'en': 'This delivery does not belong to you; it was not added to your account.',
  },
  'Bu ürün şu an satın alınamaz.': {
    'tk': 'Bu önümi häzir satyn alyp bolmaýar.',
    'ru': 'Этот товар сейчас нельзя купить.',
    'en': 'This product cannot be purchased right now.',
  },
  'Cam Dostu': {
    'tk': 'Aýnanyň dosty',
    'ru': 'Друг стекла',
    'en': 'Glass Friend',
  },
  'Dayanıklı, geri dönüşümlü kumaştan okul çantası': {
    'tk': 'Çydamly, gaýtadan işlenen matadan mekdep sumkasy',
    'ru': 'Школьный рюкзак из прочной переработанной ткани',
    'en': 'Durable school backpack made from recycled fabric',
  },
  'Defter': {'tk': 'Depder', 'ru': 'Тетрадь', 'en': 'Notebook'},
  'Doğa seninle daha temiz!': {
    'tk': 'Tebigat seniň bilen has arassa!',
    'ru': 'Природа с тобой чище!',
    'en': 'Nature is cleaner with you!',
  },
  'Dünya Kahramanı': {
    'tk': 'Ýer şarynyň gahrymany',
    'ru': 'Герой Земли',
    'en': 'Earth Hero',
  },
  'Dünya Kahramanı Rozeti': {
    'tk': 'Ýer şarynyň gahrymany nyşany',
    'ru': 'Значок «Герой Земли»',
    'en': 'Earth Hero Badge',
  },
  'Eco Kahramanı': {'tk': 'Eko gahryman', 'ru': 'Эко-герой', 'en': 'Eco Hero'},
  'EcoPoint\'e Aktarma': {
    'tk': 'EcoPoint-a geçirmek',
    'ru': 'Перенос в EcoPoint',
    'en': 'Transfer to EcoPoint',
  },
  'Ekrandaki kod parlak ve net olsun; görevli bu kodu taradığında teslimat başlatılabilir.':
      {
        'tk': 'Ekrandaky kod ýagty we aýdyň bolsun; jogapkär işgär kody okadanda tabşyryşy başlap bolýar.',
        'ru': 'Код на экране должен быть ярким и чётким; когда сотрудник отсканирует его, доставка начнётся.',
        'en': 'Keep the code on screen bright and clear; the delivery can begin when the staff member scans it.',
      },
  'En az 3 karakter gir': {
    'tk': 'Iň azyndan 3 nyşan giriz',
    'ru': 'Введите не менее 3 символов',
    'en': 'Enter at least 3 characters',
  },
  'Fidan': {'tk': 'Agaç', 'ru': 'Саженец', 'en': 'Seedling'},
  'Fiyat: {puan} puan': {
    'tk': 'Bahasy: {puan} bal',
    'ru': 'Цена: {puan} баллов',
    'en': 'Price: {puan} points',
  },
  'Geri': {'tk': 'Yza', 'ru': 'Назад', 'en': 'Back'},
  'Geri Dön': {'tk': 'Yza dolan', 'ru': 'Вернуться', 'en': 'Go Back'},
  'Geri Dönüştürülen': {
    'tk': 'Gaýtadan işlenen',
    'ru': 'Переработано',
    'en': 'Recycled',
  },
  'Geri Dönüştürülmüş': {
    'tk': 'Gaýtadan işlenilen',
    'ru': 'Переработанный',
    'en': 'Recycled',
  },
  'Geri Dönüşümlü Klasör': {
    'tk': 'Gaýtadan işlenen bukja',
    'ru': 'Перерабатываемая папка',
    'en': 'Recycled Folder',
  },
  'Geri dönüşümlü malzemeden su matarası': {
    'tk': 'Gaýtadan işlenen materialdan suw gaby',
    'ru': 'Бутылка для воды из переработанного материала',
    'en': 'Water bottle made from recycled material',
  },
  'Geçersiz adet.': {
    'tk': 'Sany nädogry.',
    'ru': 'Неверное количество.',
    'en': 'Invalid quantity.',
  },
  'Görevlinin gösterdiği teslimat QR kodunu bu alana okut': {
    'tk': 'Jogapkär işgäriň görkezýän tabşyryş QR koduny şu ýere okat',
    'ru': 'Отсканируйте здесь QR-код доставки, который показывает сотрудник',
    'en': 'Scan the delivery QR code shown by the staff member here',
  },
  'Görevliye teslimatta bu kodu göster': {
    'tk': 'Tabşyranyňda bu kody jogapkär işgäre görkez',
    'ru': 'При сдаче покажите этот код сотруднику',
    'en': 'Show this code to the staff member when delivering',
  },
  'Henüz puan yok': {
    'tk': 'Entek bal ýok',
    'ru': 'Пока нет баллов',
    'en': 'No points yet',
  },
  'Henüz rozet kazanmadın. İlk teslimatını tamamla!': {
    'tk': 'Entek nyşan gazanmadyň. Ilkinji tabşyryşyňy tamamla!',
    'ru': 'Вы ещё не получили значков. Завершите первую доставку!',
    'en': 'You haven\'t earned any badges yet. Complete your first delivery!',
  },
  'Henüz teslimat yok. QR kodu okutup ilk puanını kazan!': {
    'tk': 'Entek tabşyryş ýok. QR kody okadyp, ilkinji balyňy gazan!',
    'ru': 'Доставок пока нет. Отсканируйте QR-код и заработайте первые баллы!',
    'en': 'No deliveries yet. Scan a QR code to earn your first points!',
  },
  'İlk atık teslimatını tamamladın!': {
    'tk': 'Ilkinji galyndy tabşyryşyňy tamamladyň!',
    'ru': 'Вы завершили первую доставку отходов!',
    'en': 'You completed your first waste delivery!',
  },
  'İlk Teslimat': {
    'tk': 'Ilkinji tabşyryş',
    'ru': 'Первая доставка',
    'en': 'First Delivery',
  },
  'İşlem ID': {
    'tk': 'Amalyň ID-si',
    'ru': 'ID операции',
    'en': 'Transaction ID',
  },
  'İşlem Numarası': {
    'tk': 'Amalyň belgisi',
    'ru': 'Номер операции',
    'en': 'Transaction Number',
  },
  'İşlem Tamamlanmadı': {
    'tk': 'Amal tamamlanmady',
    'ru': 'Операция не завершена',
    'en': 'Transaction Not Completed',
  },
  'Kalem Seti': {
    'tk': 'Galam toplumy',
    'ru': 'Набор карандашей',
    'en': 'Pencil Set',
  },
  'Kamera izni gerekli. Ayarlardan kamera iznini etkinleştirip tekrar dene.': {
    'tk': 'Kamera rugsady gerek. Sazlamalardan kamera rugsadyny açyp, gaýtadan synanyş.',
    'ru': 'Требуется разрешение на камеру. Включите разрешение камеры в настройках и попробуйте снова.',
    'en': 'Camera permission is required. Enable camera permission in settings and try again.',
  },
  'Kameraya erişilemiyor': {
    'tk': 'Kamera girip bolmaýar',
    'ru': 'Нет доступа к камере',
    'en': 'Cannot access camera',
  },
  'Kapat': {'tk': 'Ýap', 'ru': 'Закрыть', 'en': 'Close'},
  'Karbon tasarrufu: {değer} (varsayımsal tahmin)': {
    'tk': 'Uglerod tygşytlamasy: {değer} (çaklama)',
    'ru': 'Экономия углерода: {değer} (расчётно)',
    'en': 'Carbon savings: {değer} (estimate)',
  },
  'Kayıt sırasında bir sorun oluştu. Lütfen tekrar dene.': {
    'tk': 'Hasaba alnanda näsazlyk ýüze çykdy. Haýyş, gaýtadan synanyş.',
    'ru': 'При сохранении произошла ошибка. Попробуйте снова.',
    'en': 'Something went wrong while saving. Please try again.',
  },
  'Kazanılan Puan': {
    'tk': 'Gazanylan bal',
    'ru': 'Заработанные баллы',
    'en': 'Points Earned',
  },
  'Kazanıldı:': {'tk': 'Gazanyldy:', 'ru': 'Начислено:', 'en': 'Earned:'},
  'Kitap': {'tk': 'Kitap', 'ru': 'Книга', 'en': 'Book'},
  'Kolektif başarı rozeti': {
    'tk': 'Bilelikdäki üstünlik nyşany',
    'ru': 'Коллективный значок достижения',
    'en': 'Collective achievement badge',
  },
  'Kâğıt Koruyucusu': {
    'tk': 'Kagyzyň goragçysy',
    'ru': 'Защитник бумаги',
    'en': 'Paper Guardian',
  },
  'Küçük adımlar, büyük değişimler.': {
    'tk': 'Kiçi ädimler, uly özgerişler.',
    'ru': 'Маленькие шаги — большие перемены.',
    'en': 'Small steps, big changes.',
  },
  'Kırtasiye': {'tk': 'Kanselýariýa', 'ru': 'Канцтовары', 'en': 'Stationery'},
  'Matara': {'tk': 'Suw gaby', 'ru': 'Бутылка для воды', 'en': 'Water Bottle'},
  'Mağaza': {'tk': 'Dükan', 'ru': 'Магазин', 'en': 'Store'},
  'Mağaza şu an boş': {
    'tk': 'Dükan häzir boş',
    'ru': 'Магазин сейчас пуст',
    'en': 'The store is empty right now',
  },
  'Metal Ustası': {
    'tk': 'Metal ussady',
    'ru': 'Мастер металла',
    'en': 'Metal Master',
  },
  'Mevcut Puanın': {
    'tk': 'Häzirki balyň',
    'ru': 'Ваш баланс',
    'en': 'Current Points',
  },
  'Okul Adı': {
    'tk': 'Mekdebiň ady',
    'ru': 'Название школы',
    'en': 'School Name',
  },
  'Okul adı gerekli': {
    'tk': 'Mekdebiň ady hökmany',
    'ru': 'Укажите название школы',
    'en': 'School name is required',
  },
  'Orman': {'tk': 'Tokaý', 'ru': 'Лес', 'en': 'Forest'},
  'Plastik Kahramanı': {
    'tk': 'Plastmassa gahrymany',
    'ru': 'Герой пластика',
    'en': 'Plastic Hero',
  },
  'Profil': {'tk': 'Profil', 'ru': 'Профиль', 'en': 'Profile'},
  'Profil bulunamadı': {
    'tk': 'Profil tapylmady',
    'ru': 'Профиль не найден',
    'en': 'Profile not found',
  },
  'Profil kaydedilemedi. Lütfen tekrar dene.': {
    'tk': 'Profil ýatda saklanyp bilmedi. Haýyş, gaýtadan synanyş.',
    'ru': 'Не удалось сохранить профиль. Попробуйте снова.',
    'en': 'Could not save profile. Please try again.',
  },
  'Profil yalnızca bu cihazda saklanır; internet gerekmez.': {
    'tk': 'Profil diňe şu enjamda saklanýar; internet gerek däl.',
    'ru': 'Профиль хранится только на этом устройстве; интернет не нужен.',
    'en': 'The profile is stored only on this device; no internet needed.',
  },
  'Profili Düzenle': {
    'tk': 'Profili redaktirle',
    'ru': 'Редактировать профиль',
    'en': 'Edit Profile',
  },
  'Profilin, puan geçmişin, rozetlerin ve ödül siparişlerin bu cihazdan kalıcı olarak silinecek. Bu işlem geri alınamaz.':
      {
        'tk': 'Profiliň, bal taryhyň, nyşanlaryň we baýrak sargytlaryň şu enjamdan hemişelik pozular. Bu amaly yzyna gaýtaryp bolmaýar.',
        'ru': 'Ваш профиль, история баллов, значки и заказы наград будут навсегда удалены с этого устройства. Это действие нельзя отменить.',
        'en': 'Your profile, points history, badges, and reward orders will be permanently deleted from this device. This action cannot be undone.',
      },
  'Profilini Oluştur': {
    'tk': 'Profiliňi döret',
    'ru': 'Создайте профиль',
    'en': 'Create Your Profile',
  },
  'Profilini oluşturduktan sonra burada QR kodunuzu görebilirsiniz.': {
    'tk': 'Profiliňi döredeniňden soň QR koduňy şu ýerde görüp bilersiň.',
    'ru': 'После создания профиля вы сможете увидеть здесь свой QR-код.',
    'en': 'After creating your profile, you can see your QR code here.',
  },
  'Puan': {'tk': 'Bal', 'ru': 'Баллы', 'en': 'Points'},
  'Puan Geçmişi': {
    'tk': 'Ballaryň taryhy',
    'ru': 'История баллов',
    'en': 'Points History',
  },
  'Puan kazandığında ve rozet takıldığında bildirimler burada görünür.': {
    'tk': 'Bal gazananyňda we nyşan alanyňda bildirişler şu ýerde görüner.',
    'ru': 'Когда вы получаете баллы или значок, уведомления появляются здесь.',
    'en': 'When you earn points or receive a badge, notifications appear here.',
  },
  'Puanlar': {'tk': 'Ballar', 'ru': 'Баллы', 'en': 'Points'},
  'Puanları Hesabıma Ekle': {
    'tk': 'Ballary hasabyma goş',
    'ru': 'Добавить баллы на счёт',
    'en': 'Add Points to My Account',
  },
  'Puanların hesabına eklendi': {
    'tk': 'Ballaryň hasabyňa goşuldy',
    'ru': 'Баллы добавлены на ваш счёт',
    'en': 'Points added to your account',
  },
  'QR Okunamadı': {
    'tk': 'QR kod okalmady',
    'ru': 'QR не распознан',
    'en': 'QR Not Read',
  },
  'QR Tara': {'tk': 'QR kody oka', 'ru': 'Сканировать QR', 'en': 'Scan QR'},
  'Rozet': {'tk': 'Nyşan', 'ru': 'Значок', 'en': 'Badge'},
  'Satın Al': {'tk': 'Satyn al', 'ru': 'Купить', 'en': 'Buy'},
  'Satın alma tamamlanamadı. Lütfen tekrar dene.': {
    'tk': 'Satyn alyş tamamlanyp bilmedi. Haýyş, gaýtadan synanyş.',
    'ru': 'Не удалось завершить покупку. Попробуйте снова.',
    'en': 'Could not complete the purchase. Please try again.',
  },
  'Seviyen': {'tk': 'Derejäň', 'ru': 'Ваш уровень', 'en': 'Your Level'},
  'Sil': {'tk': 'Poz', 'ru': 'Удалить', 'en': 'Delete'},
  'Son Teslimatlar': {
    'tk': 'Soňky tabşyryşlar',
    'ru': 'Последние доставки',
    'en': 'Recent Deliveries',
  },
  'Stok: {adet} adet': {
    'tk': 'Gor: {adet} sany',
    'ru': 'В наличии: {adet} шт.',
    'en': 'Stock: {adet} pcs',
  },
  'Stokta yok': {
    'tk': 'Ätiýaçlykda ýok',
    'ru': 'Нет в наличии',
    'en': 'Out of stock',
  },
  'Sürgün': {'tk': 'Baldak', 'ru': 'Побег', 'en': 'Shoot'},
  'Sınıf (ör. 5-A)': {
    'tk': 'Synp (mysal üçin, 5-A)',
    'ru': 'Класс (например, 5-А)',
    'en': 'Class (e.g., 5-A)',
  },
  'Sınıf gerekli': {
    'tk': 'Synp hökmany',
    'ru': 'Укажите класс',
    'en': 'Class is required',
  },
  'Sırt Çantası': {'tk': 'Arka sumkasy', 'ru': 'Рюкзак', 'en': 'Backpack'},
  'Tekrar Dene': {
    'tk': 'Gaýtadan synanyş',
    'ru': 'Попробовать снова',
    'en': 'Try Again',
  },
  'Teslim Tarihi': {
    'tk': 'Tabşyryş senesi',
    'ru': 'Дата доставки',
    'en': 'Delivery Date',
  },
  'Teslimat Doğrulandı!': {
    'tk': 'Tabşyryş tassyklandy!',
    'ru': 'Доставка подтверждена!',
    'en': 'Delivery Confirmed!',
  },
  'Teslimat Makbuzunu Tara': {
    'tk': 'Tabşyryş tassyknamasyny oka',
    'ru': 'Сканировать квитанцию доставки',
    'en': 'Scan Delivery Receipt',
  },
  'Teslimat onaylanamadı. Tekrar dene.': {
    'tk': 'Tabşyryş tassyklanyp bilmedi. Gaýtadan synanyş.',
    'ru': 'Не удалось подтвердить доставку. Попробуйте снова.',
    'en': 'Delivery could not be confirmed. Try again.',
  },
  'Teslimat onaylandı': {
    'tk': 'Tabşyryş tassyklandy',
    'ru': 'Доставка подтверждена',
    'en': 'Delivery confirmed',
  },
  'Teslimat Puanı': {
    'tk': 'Tabşyryş baly',
    'ru': 'Баллы за доставку',
    'en': 'Delivery Points',
  },
  'Topladığın atıklar puanına dönüşür, puanlarınla okul eşyalarına sahip ol!': {
    'tk': 'Toplan galyndylaryň bala öwrülýär, ballaryň bilen mekdep esbaplaryny satyn alyp bilersiň!',
    'ru': 'Собранные отходы превращаются в баллы, а за баллы можно получить школьные принадлежности!',
    'en': 'The waste you collect turns into points, and you can use your points to get school supplies!',
  },
  'Toplam Atık': {
    'tk': 'Jemi galyndy',
    'ru': 'Всего отходов',
    'en': 'Total Waste',
  },
  'Toplam Puan': {'tk': 'Jemi bal', 'ru': 'Всего баллов', 'en': 'Total Points'},
  'Toplam Puanın': {
    'tk': 'Jemi balyň',
    'ru': 'Всего баллов',
    'en': 'Total Points',
  },
  'Toplamda 25 kilogram atık teslim ettin.': {
    'tk': 'Jemi 25 kilogram galyndy tabşyrdyň.',
    'ru': 'Всего вы сдали 25 килограммов отходов.',
    'en': 'You have delivered a total of 25 kilograms of waste.',
  },
  'Toplamda 5 kilogram atık teslim ettin.': {
    'tk': 'Jemi 5 kilogram galyndy tabşyrdyň.',
    'ru': 'Всего вы сдали 5 килограммов отходов.',
    'en': 'You have delivered a total of 5 kilograms of waste.',
  },
  'Tüm veriler silinsin mi?': {
    'tk': 'Ähli maglumatlar pozulsynmy?',
    'ru': 'Удалить все данные?',
    'en': 'Delete all data?',
  },
  'Tümünü Gör': {'tk': 'Hemmesini gör', 'ru': 'Смотреть все', 'en': 'See All'},
  'Yaprak': {'tk': 'Ýaprak', 'ru': 'Лист', 'en': 'Leaf'},
  'Yaş grubuna uygun okuma kitabı': {
    'tk': 'Ýaş toparyna laýyk okalýan kitap',
    'ru': 'Книга для чтения, подходящая по возрасту',
    'en': 'Age-appropriate reading book',
  },
  'Yaşam Bahçesi': {
    'tk': 'Durmuş bagy',
    'ru': 'Сад жизни',
    'en': 'Garden of Life',
  },
  'Yeni rozet': {'tk': 'Täze nyşan', 'ru': 'Новый значок', 'en': 'New badge'},
  'Yeni rozet: {rozet adı}': {
    'tk': 'Täze nyşan: {rozet adı}',
    'ru': 'Новый значок: {rozet adı}',
    'en': 'New badge: {rozet adı}',
  },
  'Yeniden Tara': {
    'tk': 'Gaýtadan oka',
    'ru': 'Сканировать снова',
    'en': 'Scan Again',
  },
  'Yerel Verileri Sıfırla': {
    'tk': 'Ýerli maglumatlary nolla',
    'ru': 'Сбросить локальные данные',
    'en': 'Reset Local Data',
  },
  'Yetersiz puan': {
    'tk': 'Bal ýeterlik däl',
    'ru': 'Недостаточно баллов',
    'en': 'Insufficient points',
  },
  'Yetersiz puan bakiyesi.': {
    'tk': 'Hasapdaky bal ýeterlik däl.',
    'ru': 'Недостаточно баллов на счету.',
    'en': 'Insufficient point balance.',
  },
  'Yetersiz puan! {eksik puan} puandan fazlasına ihtiyacın var.': {
    'tk': 'Bal ýeterlik däl! Saňa ýene {eksik puan} bal gerek.',
    'ru': 'Недостаточно баллов! Вам нужно ещё {eksik puan} баллов.',
    'en': 'Not enough points! You need {eksik puan} more points.',
  },
  '{atık türü} teslim edildi · {ağırlık}': {
    'tk': '{atık türü} tabşyryldy · {ağırlık}',
    'ru': '{atık türü} доставлено · {ağırlık}',
    'en': '{atık türü} delivered · {ağırlık}',
  },
  '{atık türü} · {ağırlık}': {
    'tk': '{atık türü} · {ağırlık}',
    'ru': '{atık türü} · {ağırlık}',
    'en': '{atık türü} · {ağırlık}',
  },
  '{atık türü} · {ağırlık} · +{puan} puan': {
    'tk': '{atık türü} · {ağırlık} · +{puan} bal',
    'ru': '{atık türü} · {ağırlık} · +{puan} баллов',
    'en': '{atık türü} · {ağırlık} · +{puan} points',
  },
  '{haftalık kg} / {hedef kg} kg': {
    'tk': '{haftalık kg} / {hedef kg} kg',
    'ru': '{haftalık kg} / {hedef kg} kg',
    'en': '{haftalık kg} / {hedef kg} kg',
  },
  '{mevcut kg} / {hedef kg} kg': {
    'tk': '{mevcut kg} / {hedef kg} kg',
    'ru': '{mevcut kg} / {hedef kg} kg',
    'en': '{mevcut kg} / {hedef kg} kg',
  },
  '{puan} PUAN': {
    'tk': '{puan} BAL',
    'ru': '{puan} БАЛЛОВ',
    'en': '{puan} POINTS',
  },
  '{ödül adı} ×{adet} · −{puan} puan · Sipariş: {tarih}': {
    'tk': '{ödül adı} ×{adet} · −{puan} bal · Sargyt: {tarih}',
    'ru': '{ödül adı} ×{adet} · −{puan} баллов · Заказ: {tarih}',
    'en': '{ödül adı} ×{adet} · −{puan} points · Order: {tarih}',
  },
  '{ödül adı} ödülü alındı ×{adet} · −{puan} puan': {
    'tk': '{ödül adı} baýragy alyndy ×{adet} · −{puan} bal',
    'ru': 'Награда {ödül adı} получена ×{adet} · −{puan} баллов',
    'en': '{ödül adı} reward claimed ×{adet} · −{puan} points',
  },
  '{ödül adı} ödülü alındı!': {
    'tk': '{ödül adı} baýragy alyndy!',
    'ru': 'Награда {ödül adı} получена!',
    'en': '{ödül adı} reward claimed!',
  },
  'Ödül': {'tk': 'Baýrak', 'ru': 'Награда', 'en': 'Reward'},
  'Ödül alındı!': {
    'tk': 'Baýrak alyndy!',
    'ru': 'Награда получена!',
    'en': 'Reward claimed!',
  },
  'Ödül Harcaması': {
    'tk': 'Baýrak üçin çykdajy',
    'ru': 'Трата на награду',
    'en': 'Reward Spending',
  },
  'Ödül Mağazası': {
    'tk': 'Baýrak dükany',
    'ru': 'Магазин наград',
    'en': 'Reward Store',
  },
  'Ödüller okul yetkilileri tarafından tanımlanır.': {
    'tk': 'Baýraklar mekdebiň jogapkär işgärleri tarapyndan kesgitlenýär.',
    'ru': 'Награды определяются сотрудниками школы.',
    'en': 'Rewards are defined by school staff.',
  },
  'Önce bir öğrenci profili oluşturmalısın.': {
    'tk': 'Ilki okuwçy profilini döretmeli.',
    'ru': 'Сначала нужно создать профиль ученика.',
    'en': 'You must create a student profile first.',
  },
  'Önce profilini oluştur.': {
    'tk': 'Ilki profiliňi döret.',
    'ru': 'Сначала создайте профиль.',
    'en': 'Create your profile first.',
  },
  'Öğrenci numarası (isteğe bağlı)': {
    'tk': 'Okuwçy belgisi (islege görä)',
    'ru': 'Номер ученика (необязательно)',
    'en': 'Student number (optional)',
  },
  'Öğrenci QR Kodum': {
    'tk': 'Okuwçy QR kodum',
    'ru': 'Мой QR-код ученика',
    'en': 'My Student QR Code',
  },
  'Öğretmeninden teslim alabilirsin 🎁': {
    'tk': 'Mugallymyňdan alyp bilersiň 🎁',
    'ru': 'Ты можешь получить у учителя 🎁',
    'en': 'You can get it from your teacher 🎁',
  },
  'Ürün bulunamadı.': {
    'tk': 'Önüm tapylmady.',
    'ru': 'Товар не найден.',
    'en': 'Product not found.',
  },
  'Ürün satışta değil.': {
    'tk': 'Önüm satuwda däl.',
    'ru': 'Товар не продаётся.',
    'en': 'Product is not for sale.',
  },
  'Ürün stokta yok.': {
    'tk': 'Önüm ätiýaçlykda ýok.',
    'ru': 'Товара нет в наличии.',
    'en': 'Product is out of stock.',
  },
  '* {karbon notu}': {
    'tk': '* {karbon notu}',
    'ru': '* {karbon notu}',
    'en': '* {karbon notu}',
  },
  'Atık türü dağılımı (kg)': {
    'tk': 'Galyndylaryň görnüşler boýunça paýlanyşy (kg)',
    'ru': 'Распределение отходов по типам (кг)',
    'en': 'Waste type distribution (kg)',
  },
  'Atık Türü Seçin': {
    'tk': 'Galyndynyň görnüşini saýlaň',
    'ru': 'Выберите тип отходов',
    'en': 'Select Waste Type',
  },
  'Atıklar değer, doğa gelecek.': {
    'tk': 'Galyndy gymmatlykdyr, tebigat geljekdir.',
    'ru': 'Отходы — это ценность, природа — это будущее.',
    'en': 'Waste is value, nature is the future.',
  },
  'Açık': {'tk': 'Açyk', 'ru': 'Светлая', 'en': 'Light'},
  'Ağırlık (kg)': {'tk': 'Agram (kg)', 'ru': 'Вес (кг)', 'en': 'Weight (kg)'},
  'Ağırlık en az {min ağırlık} olmalı.': {
    'tk': 'Agram iň azyndan {min ağırlık} bolmaly.',
    'ru': 'Вес должен быть не менее {min ağırlık}.',
    'en': 'Weight must be at least {min ağırlık}.',
  },
  'Ağırlık geçersiz; sayı girin.': {
    'tk': 'Agram nädogry; san giriziň.',
    'ru': 'Неверный вес; введите число.',
    'en': 'Invalid weight; enter a number.',
  },
  'Başla': {'tk': 'Başla', 'ru': 'Начать', 'en': 'Start'},
  'Bozuk veya geçersiz yedek dosyası.': {
    'tk': 'Ätiýaçlyk nusga faýly zaýalanan ýa-da nädogry.',
    'ru': 'Повреждённый или недействительный файл резервной копии.',
    'en': 'Corrupted or invalid backup file.',
  },
  'Bu atık türü devre dışı; ayarlardan bakın.': {
    'tk': 'Bu galyndy görnüşi öçürilen; sazlamalardan barlaň.',
    'ru': 'Этот тип отходов отключён; проверьте настройки.',
    'en': 'This waste type is disabled; check settings.',
  },
  'Bu bilgiler yalnızca cihazında saklanır ve teslimat kayıtlarında görevli kimliği olarak kullanılır.':
      {
        'tk': 'Bu maglumatlar diňe enjamyňyzda saklanýar we tabşyryş ýazgylarynda jogapkär işgäriň şahsyýetini görkezmek üçin ulanylýar.',
        'ru': 'Эти данные хранятся только на вашем устройстве и используются как идентификатор сотрудника в записях доставок.',
        'en': 'This information is stored only on your device and is used as the staff identity in delivery records.',
      },
  'Bu bir teslimat makbuzu; buraya öğrenci kimlik QR okutulmalı.': {
    'tk': 'Bu tabşyryş tassyknamasy; şu ýerde okuwçynyň şahsyýet QR kody okadylmaly.',
    'ru': 'Это квитанция доставки; сюда нужно отсканировать QR-код ученика.',
    'en': 'This is a delivery receipt; a student ID QR must be scanned here.',
  },
  'Bu hafta (kg)': {
    'tk': 'Şu hepde (kg)',
    'ru': 'На этой неделе (кг)',
    'en': 'This week (kg)',
  },
  'Bugün': {'tk': 'Şu gün', 'ru': 'Сегодня', 'en': 'Today'},
  'Bugün de doğa için birlikteyiz.': {
    'tk': 'Şu gün hem tebigat üçin bilelikde hereket edýäris.',
    'ru': 'Сегодня мы вместе ради природы.',
    'en': 'Today we act together for nature.',
  },
  'Bugünkü Teslimat': {
    'tk': 'Şu günki tabşyryş',
    'ru': 'Доставок сегодня',
    'en': 'Today\'s Deliveries',
  },
  'Cam şişeler ve kavanozlar': {
    'tk': 'Aýna çüýşeler we bankalar',
    'ru': 'Стеклянные бутылки и банки',
    'en': 'Glass bottles and jars',
  },
  'Cmt': {'tk': 'Şen', 'ru': 'Сб', 'en': 'Sat'},
  'CO₂ tasarrufu*': {
    'tk': 'CO₂ tygşytlamasy*',
    'ru': 'Экономия CO₂*',
    'en': 'CO₂ savings*',
  },
  'Cum': {'tk': 'Juma', 'ru': 'Пт', 'en': 'Fri'},
  'Dağıtılan puan': {
    'tk': 'Paýlanan ballar',
    'ru': 'Распределённые баллы',
    'en': 'Points distributed',
  },
  'Defter, gazete ve kağıtlar': {
    'tk': 'Depderler, gazetler we kagyzlar',
    'ru': 'Тетради, газеты и бумага',
    'en': 'Notebooks, newspapers and paper',
  },
  'Desteklenmeyen QR türü.': {
    'tk': 'Goldanylmaýan QR görnüşi.',
    'ru': 'Неподдерживаемый тип QR.',
    'en': 'Unsupported QR type.',
  },
  'Devre dışı': {'tk': 'Öçürilen', 'ru': 'Отключено', 'en': 'Disabled'},
  'Doğrulandı, tartım ekranı açılıyor...': {
    'tk': 'Tassyklandy, agram çekmek sahypasy açylýar...',
    'ru': 'Подтверждено, открывается экран взвешивания...',
    'en': 'Confirmed, opening weighing screen...',
  },
  'EcoCollect çevrimdışı çalışır; tüm veriler yalnızca bu cihazda saklanır.': {
    'tk': 'EcoCollect internetsiz işleýär; ähli maglumatlar diňe şu enjamda saklanýar.',
    'ru': 'EcoCollect работает автономно; все данные хранятся только на этом устройстве.',
    'en': 'EcoCollect works offline; all data is stored only on this device.',
  },
  'Evet, sıfırla': {
    'tk': 'Hawa, nolla',
    'ru': 'Да, сбросить',
    'en': 'Yes, reset',
  },
  'Geçersiz oran.': {
    'tk': 'Nädogry gatnaşyk.',
    'ru': 'Неверный коэффициент.',
    'en': 'Invalid rate.',
  },
  'Geçmiş': {'tk': 'Taryh', 'ru': 'История', 'en': 'History'},
  'Görevli': {'tk': 'Jogapkär işgär', 'ru': 'Сотрудник', 'en': 'Staff'},
  'Görevli profili oluştur': {
    'tk': 'Jogapkär işgäriň profilini döret',
    'ru': 'Создайте профиль сотрудника',
    'en': 'Create Staff Profile',
  },
  'Haftalık İstatistik': {
    'tk': 'Hepdelik statistika',
    'ru': 'Статистика за неделю',
    'en': 'Weekly Statistics',
  },
  'Henüz teslimat yok. İlk öğrenci QR kodunu okut.': {
    'tk': 'Entek tabşyryş ýok. Ilkinji okuwçynyň QR koduny okat.',
    'ru': 'Доставок пока нет. Отсканируйте первый QR-код ученика.',
    'en': 'No deliveries yet. Scan the first student QR code.',
  },
  'Hesaplanan Puan': {
    'tk': 'Hasaplanan bal',
    'ru': 'Рассчитанные баллы',
    'en': 'Calculated Points',
  },
  'İsim (en az 2 karakter) ve toplama noktası zorunludur.': {
    'tk': 'At (iň azyndan 2 nyşan) we ýygnama nokady hökmany.',
    'ru': 'Имя (не менее 2 символов) и пункт сбора обязательны.',
    'en': 'Name (at least 2 characters) and collection point are required.',
  },
  'İçe Aktar': {'tk': 'Import et', 'ru': 'Импортировать', 'en': 'Import'},
  'İçe aktarım tamamlanamadı.': {
    'tk': 'Import tamamlanyp bilmedi.',
    'ru': 'Не удалось импортировать.',
    'en': 'Import could not be completed.',
  },
  'İşlem No': {'tk': 'Amalyň belgisi', 'ru': '№ операции', 'en': 'Trans. No'},
  'İşlem numarası kopyalandı': {
    'tk': 'Amalyň belgisi göçürildi',
    'ru': 'Номер операции скопирован',
    'en': 'Transaction number copied',
  },
  'İşlem numarasını kopyala': {
    'tk': 'Amalyň belgisini göçür',
    'ru': 'Копировать номер операции',
    'en': 'Copy transaction number',
  },
  'JSON yedek dışa aktar': {
    'tk': 'JSON ätiýaçlyk nusgasyny eksport et',
    'ru': 'Экспортировать JSON-резервную копию',
    'en': 'Export JSON backup',
  },
  'JSON yedek içe aktar (birleştir)': {
    'tk': 'JSON ätiýaçlyk nusgasyny import et (birleşdir)',
    'ru': 'Импортировать JSON-копию (объединить)',
    'en': 'Import JSON backup (merge)',
  },
  'JSON yedeği yapıştır': {
    'tk': 'JSON ätiýaçlyk nusgasyny şu ýere goý',
    'ru': 'Вставьте JSON-копию',
    'en': 'Paste JSON backup',
  },
  'Karton kutular ve mukavva': {
    'tk': 'Karton gutular we galyň karton',
    'ru': 'Картонные коробки и картон',
    'en': 'Cardboard boxes and paperboard',
  },
  'Kaydediliyor…': {
    'tk': 'Ýatda saklanýar…',
    'ru': 'Сохранение…',
    'en': 'Saving…',
  },
  'Kaydet ve Makbuz QR Göster': {
    'tk': 'Ýatda sakla we tassyknamanyň QR koduny görkez',
    'ru': 'Сохранить и показать QR квитанции',
    'en': 'Save and Show Receipt QR',
  },
  'Kayıt bulunamadı.': {
    'tk': 'Ýazgy tapylmady.',
    'ru': 'Запись не найдена.',
    'en': 'Record not found.',
  },
  'kg CO₂': {'tk': 'kg CO₂', 'ru': 'кг CO₂', 'en': 'kg CO₂'},
  'Konserve ve alüminyum kutular': {
    'tk': 'Konserwa we alýumin bankalary',
    'ru': 'Жестяные и алюминиевые банки',
    'en': 'Cans and aluminum tins',
  },
  'Koyu': {'tk': 'Garaňky', 'ru': 'Тёмная', 'en': 'Dark'},
  'Oran güncellenemedi.': {
    'tk': 'Gatnaşyk täzelenip bilmedi.',
    'ru': 'Не удалось обновить коэффициент.',
    'en': 'Rate could not be updated.',
  },
  'Paz': {'tk': 'Ýek', 'ru': 'Вс', 'en': 'Sun'},
  'Per': {'tk': 'Pen', 'ru': 'Чт', 'en': 'Thu'},
  'Profil bilgileri': {
    'tk': 'Profil maglumatlary',
    'ru': 'Данные профиля',
    'en': 'Profile information',
  },
  'Profil oluşturulamadı. Lütfen tekrar deneyin.': {
    'tk': 'Profil döredilip bilmedi. Haýyş, gaýtadan synanyşyň.',
    'ru': 'Профиль не создан. Попробуйте снова.',
    'en': 'Profile could not be created. Please try again.',
  },
  'Puan oranları (puan/kg)': {
    'tk': 'Bal nyrhlary (bal/kg)',
    'ru': 'Коэффициенты баллов (баллов/кг)',
    'en': 'Point rates (points/kg)',
  },
  'Puan oranı geçersiz; ayarlardan kontrol edin.': {
    'tk': 'Bal nyrhy nädogry; sazlamalardan barlaň.',
    'ru': 'Неверный коэффициент баллов; проверьте настройки.',
    'en': 'Invalid point rate; check settings.',
  },
  'Pzt': {'tk': 'Duş', 'ru': 'Пн', 'en': 'Mon'},
  'QR okunamadı: {hata}': {
    'tk': 'QR kod okalmady: {hata}',
    'ru': 'QR не распознан: {hata}',
    'en': 'QR could not be read: {hata}',
  },
  'QR okunamadı; tekrar deneyin.': {
    'tk': 'QR kod okalmady; gaýtadan synanyň.',
    'ru': 'QR не распознан; попробуйте снова.',
    'en': 'QR could not be read; please try again.',
  },
  'Raporlar': {'tk': 'Hasabatlar', 'ru': 'Отчёты', 'en': 'Reports'},
  'Sal': {'tk': 'Siş', 'ru': 'Вт', 'en': 'Tue'},
  'Sistem': {'tk': 'Ulgam', 'ru': 'Системная', 'en': 'System'},
  'Son 7 gün': {
    'tk': 'Soňky 7 gün',
    'ru': 'Последние 7 дней',
    'en': 'Last 7 days',
  },
  'Son İşlemler': {
    'tk': 'Soňky amallar',
    'ru': 'Последние операции',
    'en': 'Recent Transactions',
  },
  'Tek seferde en fazla {max ağırlık} kabul ediliyor.': {
    'tk': 'Bir gezekde iň köp {max ağırlık} kabul edilýär.',
    'ru': 'За один раз принимается не более {max ağırlık}.',
    'en': 'At most {max ağırlık} is accepted at once.',
  },
  'Tema': {'tk': 'Tema', 'ru': 'Тема', 'en': 'Theme'},
  'Teslimat': {'tk': 'Tabşyryş', 'ru': 'Доставка', 'en': 'Delivery'},
  'Teslimat kaydedilemedi; tekrar deneyin.': {
    'tk': 'Tabşyryş ýatda saklanyp bilmedi; gaýtadan synanyň.',
    'ru': 'Не удалось сохранить доставку; попробуйте снова.',
    'en': 'Delivery could not be saved; please try again.',
  },
  'Teslimat kayıtları, puan oranları ve aktif profil kalıcı olarak silinir. Bu işlem geri alınamaz. Devam edilsin mi?':
      {
        'tk': 'Tabşyryş ýazgylary, bal nyrhlary we işjeň profil hemişelik pozular. Bu amaly yzyna gaýtaryp bolmaýar. Dowam edilmelimi?',
        'ru': 'Записи доставок, коэффициенты баллов и активный профиль будут удалены безвозвратно. Это действие нельзя отменить. Продолжить?',
        'en': 'Delivery records, point rates, and the active profile will be permanently deleted. This action cannot be undone. Continue?',
      },
  'Teslimat Tamamlandı': {
    'tk': 'Tabşyryş tamamlandy',
    'ru': 'Доставка завершена',
    'en': 'Delivery Completed',
  },
  'Toplam ağırlık': {
    'tk': 'Jemi agram',
    'ru': 'Общий вес',
    'en': 'Total weight',
  },
  'Toplam: {ağırlık}': {
    'tk': 'Jemi: {ağırlık}',
    'ru': 'Итого: {ağırlık}',
    'en': 'Total: {ağırlık}',
  },
  'Toplama Noktası': {
    'tk': 'Ýygnama nokady',
    'ru': 'Пункт сбора',
    'en': 'Collection Point',
  },
  'Toplama noktası': {
    'tk': 'Ýygnama nokady',
    'ru': 'Пункт сбора',
    'en': 'Collection point',
  },
  'Toplama noktası (örn. Okul Bahçesi)': {
    'tk': 'Ýygnama nokady (mysal üçin, mekdebiň howlusy)',
    'ru': 'Пункт сбора (например, школьный двор)',
    'en': 'Collection point (e.g., School Yard)',
  },
  'Toplama noktası belirtilmedi': {
    'tk': 'Ýygnama nokady görkezilmedi',
    'ru': 'Пункт сбора не указан',
    'en': 'Collection point not specified',
  },
  'Tüm veriler silinecek': {
    'tk': 'Ähli maglumatlar pozular',
    'ru': 'Все данные будут удалены',
    'en': 'All data will be deleted',
  },
  'Tüm veriler sıfırlandı.': {
    'tk': 'Ähli maglumatlar nollandy.',
    'ru': 'Все данные сброшены.',
    'en': 'All data has been reset.',
  },
  'Tüm verileri sıfırla': {
    'tk': 'Ähli maglumatlary nolla',
    'ru': 'Сбросить все данные',
    'en': 'Reset all data',
  },
  'Tümü': {'tk': 'Hemmesi', 'ru': 'Все', 'en': 'All'},
  'Varsayılanlara dön': {
    'tk': 'Başlangyç sazlamalara dolan',
    'ru': 'Сбросить по умолчанию',
    'en': 'Reset to Defaults',
  },
  'Veri yok.': {'tk': 'Maglumat ýok.', 'ru': 'Нет данных.', 'en': 'No data.'},
  'Yedek dosyası cihazda kaydedildi: {dosya yolu}': {
    'tk': 'Ätiýaçlyk nusga faýly enjamda ýatda saklandy: {dosya yolu}',
    'ru': 'Файл резервной копии сохранён на устройстве: {dosya yolu}',
    'en': 'Backup file saved on device: {dosya yolu}',
  },
  'Yedek JSON içeriğini buraya yapıştırın…': {
    'tk': 'Ätiýaçlyk nusganyň JSON mazmunyny şu ýere goýuň…',
    'ru': 'Вставьте сюда содержимое JSON-копии…',
    'en': 'Paste backup JSON content here…',
  },
  'Yedek kaydedildi': {
    'tk': 'Ätiýaçlyk nusga ýatda saklandy',
    'ru': 'Резервная копия сохранена',
    'en': 'Backup saved',
  },
  'Yedek ve taşıma': {
    'tk': 'Ätiýaçlyk nusga we geçiriş',
    'ru': 'Резервная копия и перенос',
    'en': 'Backup and Transfer',
  },
  'Yeni Teslimat': {
    'tk': 'Täze tabşyryş',
    'ru': 'Новая доставка',
    'en': 'New Delivery',
  },
  '{atık türü} oranı güncellendi. Eski teslimatlar etkilenmez.': {
    'tk': '{atık türü} üçin gatnaşyk täzelendi. Öňki tabşyryşlara täsir etmez.',
    'ru': 'Коэффициент для {atık türü} обновлён. Старые доставки не затронуты.',
    'en': 'Rate for {atık türü} updated. Past deliveries are not affected.',
  },
  '{sayı} kayıt içe aktarıldı.': {
    'tk': '{sayı} ýazgy import edildi.',
    'ru': 'Импортировано записей: {sayı}.',
    'en': '{sayı} records imported.',
  },
  'Çar': {'tk': 'Çar', 'ru': 'Ср', 'en': 'Wed'},
  'Önce atık türünü seçin.': {
    'tk': 'Ilki galyndynyň görnüşini saýlaň.',
    'ru': 'Сначала выберите тип отходов.',
    'en': 'Select a waste type first.',
  },
  'Öğrenci adı veya ID ara…': {
    'tk': 'Okuwçynyň ady ýa-da ID-si boýunça gözle…',
    'ru': 'Поиск по имени или ID ученика…',
    'en': 'Search by student name or ID…',
  },
  'Öğrenci Doğrulandı': {
    'tk': 'Okuwçy tassyklandy',
    'ru': 'Ученик подтверждён',
    'en': 'Student Verified',
  },
  'Öğrenci EcoPoint uygulamasında "QR ile Puan Al" butonundan bu kodu okutmalı.':
      {
        'tk': 'Okuwçy EcoPoint programmasyndaky «QR arkaly bal al» düwmesi arkaly bu kody okatmaly.',
        'ru': 'Ученик должен отсканировать этот код в приложении EcoPoint кнопкой «Получить баллы по QR».',
        'en': 'The student must scan this code in the EcoPoint app using the "Get Points via QR" button.',
      },
  'Öğrenci QR Okut': {
    'tk': 'Okuwçynyň QR koduny oka',
    'ru': 'Сканировать QR ученика',
    'en': 'Scan Student QR',
  },
  'Öğrencinin EcoPoint uygulamasındaki kimlik QR kodunu kutucuğun içine tutun. Yalnızca öğrenci QR kabul edilir.':
      {
        'tk': 'Okuwçynyň EcoPoint programmasyndaky şahsyýet QR koduny çarçuwanyň içine tutuň. Diňe okuwçynyň QR kody kabul edilýär.',
        'ru': 'Наведите QR-код ученика из приложения EcoPoint в рамку. Принимается только QR-код ученика.',
        'en': 'Hold the student\'s identity QR code from the EcoPoint app inside the frame. Only student QR codes are accepted.',
      },
  'Şişe, poşet ve plastik kaplar': {
    'tk': 'Çüýşeler, paketler we plastmassa gaplar',
    'ru': 'Бутылки, пакеты и пластиковые контейнеры',
    'en': 'Bottles, bags and plastic containers',
  },
  // Ek arayüz metinleri
  'Dil': {'tk': 'Dil', 'ru': 'Язык', 'en': 'Language'},
  'Otomat Teslimatı': {
    'tk': 'Otomat tabşyryşy',
    'ru': 'Доставка автомата',
    'en': 'Vending Delivery',
  },
  '{adet} kalem': {
    'tk': '{adet} bölek',
    'ru': '{adet} шт.',
    'en': '{adet} items',
  },
  'Otomat teslimatı · {adet} kalem · {ağırlık}': {
    'tk': 'Otomat tabşyryşy · {adet} bölek · {ağırlık}',
    'ru': 'Доставка автомата · {adet} шт. · {ağırlık}',
    'en': 'Vending delivery · {adet} items · {ağırlık}',
  },
  'Otomat teslimatı · {adet} kalem · +{puan} puan': {
    'tk': 'Otomat tabşyryşy · {adet} bölek · +{puan} bal',
    'ru': 'Доставка автомата · {adet} шт. · +{puan} баллов',
    'en': 'Vending delivery · {adet} items · +{puan} points',
  },
  // AI Kamera sayfası
  'AI Kamera': {'tk': 'AI Kamera', 'ru': 'AI Камера', 'en': 'AI Camera'},
  'Atığı fotoğrafla: doğada kaç yılda kaybolur, ne kadar zarar verir?': {
    'tk': 'Galyndyny surata düşür: tebigatda näçe ýylda ýitýär we näçe zyýan berýär?',
    'ru': 'Сфотографируй отходы: за сколько лет они исчезнут в природе и какой вред нанесут?',
    'en': 'Photograph waste: how many years until it vanishes in nature, and how much harm does it cause?',
  },
  'Atığı çerçeveye al ve fotoğraf çek': {
    'tk': 'Galyndyny çarçuwa alyp, surat düşür',
    'ru': 'Помести отходы в рамку и сделай фото',
    'en': 'Fit the waste in the frame and take a photo',
  },
  'Fotoğraf çek, AI atıkları analiz etsin': {
    'tk': 'Surat düşür, AI galyndylary seljer',
    'ru': 'Сделай фото — ИИ проанализирует отходы',
    'en': 'Take a photo and let AI analyze the waste',
  },
  'AI analizi için API anahtarı gerekli': {
    'tk': 'AI seljermesi üçin API açar gerekli',
    'ru': 'Для ИИ-анализа нужен API-ключ',
    'en': 'An API key is required for AI analysis',
  },
  'API Anahtarı Ekle': {
    'tk': 'API açar goş',
    'ru': 'Добавить API-ключ',
    'en': 'Add API Key',
  },
  'AI Ayarları': {
    'tk': 'AI sazlamalary',
    'ru': 'Настройки ИИ',
    'en': 'AI Settings',
  },
  'Sağlayıcı': {'tk': 'Üpjün ediji', 'ru': 'Провайдер', 'en': 'Provider'},
  "Gemini'da ücretsiz kullanım kotası bulunur; OpenAI ücretlidir.": {
    'tk': 'Gemini-da mugt ulanyş kwotasy bar; OpenAI tölegli.',
    'ru': 'У Gemini есть бесплатная квота, OpenAI — платный.',
    'en': 'Gemini offers a free usage quota; OpenAI is paid.',
  },
  'API Anahtarı': {'tk': 'API açar', 'ru': 'API-ключ', 'en': 'API Key'},
  'API anahtarını buraya yapıştır': {
    'tk': 'API açary şu ýere ýelmeşdir',
    'ru': 'Вставьте API-ключ сюда',
    'en': 'Paste your API key here',
  },
  'Anahtarı göster': {
    'tk': 'Açary görkez',
    'ru': 'Показать ключ',
    'en': 'Show key',
  },
  'Anahtarı gizle': {
    'tk': 'Açary gizle',
    'ru': 'Скрыть ключ',
    'en': 'Hide key',
  },
  'Anahtar yalnızca bu cihazda saklanır.': {
    'tk': 'Açar diňe şu enjamda saklanýar.',
    'ru': 'Ключ хранится только на этом устройстве.',
    'en': 'The key is stored only on this device.',
  },
  'API anahtarı boş olamaz.': {
    'tk': 'API açar boş bolup bilemez.',
    'ru': 'API-ключ не может быть пустым.',
    'en': 'API key cannot be empty.',
  },
  'Anahtar kaydedilemedi. Lütfen tekrar dene.': {
    'tk': 'Açar ýatda saklanmady. Gaýtadan synanyş.',
    'ru': 'Не удалось сохранить ключ. Попробуйте снова.',
    'en': 'Could not save the key. Please try again.',
  },
  'API anahtarı kaydedildi.': {
    'tk': 'API açar ýatda saklandy.',
    'ru': 'API-ключ сохранён.',
    'en': 'API key saved.',
  },
  'Cihazda kullanılabilir kamera bulunamadı.': {
    'tk': 'Enjamda elýeterli kamera tapylmady.',
    'ru': 'На устройстве не найдено доступной камеры.',
    'en': 'No available camera found on this device.',
  },
  'Kamera başlatılamadı. Lütfen tekrar dene.': {
    'tk': 'Kamera işe girizilip bilinmedi. Gaýtadan synanyş.',
    'ru': 'Не удалось запустить камеру. Попробуйте снова.',
    'en': 'Could not start the camera. Please try again.',
  },
  'Fener bu cihazda kullanılamıyor.': {
    'tk': 'Fonar bu enjamda ulanyp bolmaýar.',
    'ru': 'Фонарик недоступен на этом устройстве.',
    'en': 'Flashlight is not available on this device.',
  },
  'Fotoğraf çekilemedi. Lütfen tekrar dene.': {
    'tk': 'Surat düşürip bolmady. Gaýtadan synanyş.',
    'ru': 'Не удалось сделать фото. Попробуйте снова.',
    'en': 'Could not take the photo. Please try again.',
  },
  'Feneri aç/kapat': {
    'tk': 'Fonary aç/ýap',
    'ru': 'Вкл./выкл. фонарик',
    'en': 'Toggle flashlight',
  },
  'Kamerayı değiştir': {
    'tk': 'Kamerany çalyş',
    'ru': 'Сменить камеру',
    'en': 'Switch camera',
  },
  'Fotoğraf Çek': {
    'tk': 'Surat düşür',
    'ru': 'Сделать фото',
    'en': 'Take a photo',
  },
  'AI fotoğrafı inceliyor...': {
    'tk': 'AI suraty seljerýär...',
    'ru': 'ИИ анализирует фото...',
    'en': 'AI is analyzing the photo...',
  },
  'Nesneler tanınıyor ve çevresel etkileri hesaplanıyor.': {
    'tk': 'Zatlar tanalyp, daşky gurşawa täsiri hasaplanýar.',
    'ru': 'Объекты распознаются, оценивается их влияние на природу.',
    'en': 'Objects are being recognized and their environmental impact estimated.',
  },
  'Bir nesneye dokunarak incele': {
    'tk': 'Zada degip öwren',
    'ru': 'Нажми на объект, чтобы изучить',
    'en': 'Tap an object to inspect',
  },
  'AI tahmini': {'tk': 'AI çaklamasy', 'ru': 'Оценка ИИ', 'en': 'AI estimate'},
  'AI Özeti': {'tk': 'AI gysgaça mazmuny', 'ru': 'Итог ИИ', 'en': 'AI Summary'},
  'Tespit edilen atıklar ({adet})': {
    'tk': 'Tapylan galyndylar ({adet})',
    'ru': 'Найденные отходы ({adet})',
    'en': 'Detected waste ({adet})',
  },
  'Doğada yok olma süresi': {
    'tk': 'Tebigatda ýok boluş wagty',
    'ru': 'Срок разложения в природе',
    'en': 'Time to decompose in nature',
  },
  'Çevresel zarar': {
    'tk': 'Daşky gurşawa zyýany',
    'ru': 'Вред для природы',
    'en': 'Environmental harm',
  },
  'Verdiği zarar': {
    'tk': 'Berýän zyýany',
    'ru': 'Наносимый вред',
    'en': 'Harm caused',
  },
  'Ne yapmalı?': {
    'tk': 'Näme etmeli?',
    'ru': 'Что делать?',
    'en': 'What to do?',
  },
  'Bu fotoğrafta tanınabilir atık bulunamadı. Daha yakın ve net bir fotoğrafla tekrar dene.':
      {
        'tk': 'Bu suratda tanalýan galyndy tapylmady. Has ýakyn we anyk surat bilen gaýtadan synanyş.',
        'ru': 'На этом фото не найдено распознаваемых отходов. Попробуйте снова с более близким и чётким снимком.',
        'en': 'No recognizable waste was found in this photo. Try again with a closer, sharper photo.',
      },
  'Analiz tamamlanamadı': {
    'tk': 'Seljerip bolmady',
    'ru': 'Не удалось выполнить анализ',
    'en': 'Analysis could not be completed',
  },
  'Yeni Fotoğraf Çek': {
    'tk': 'Täze surat düşür',
    'ru': 'Сделать новое фото',
    'en': 'Take a New Photo',
  },
  'AI API anahtarı girilmemiş. Ayarlardan anahtarını ekleyip tekrar dene.': {
    'tk': 'AI API açar girizilmedik. Sazlamalardan açaryňy goşup, gaýtadan synanyş.',
    'ru':
        'API-ключ ИИ не указан. Добавьте ключ в настройках и попробуйте снова.',
    'en': 'No AI API key was entered. Add your key in settings and try again.',
  },
  'API anahtarı geçersiz görünüyor. Ayarlardan kontrol et.': {
    'tk': 'API açar nädogry görünýär. Sazlamalardan barla.',
    'ru': 'Похоже, API-ключ недействителен. Проверьте его в настройках.',
    'en': 'The API key seems to be invalid. Check it in settings.',
  },
  'AI isteği sınırına ulaşıldı. Biraz sonra tekrar dene.': {
    'tk': 'AI haýyşynyň çägine ýetildi. Biraz soň gaýtadan synanyş.',
    'ru': 'Достигнут лимит запросов к ИИ. Попробуйте снова чуть позже.',
    'en': 'The AI request limit has been reached. Try again a little later.',
  },
  'İnternet bağlantısı kurulamadı. Bağlantını kontrol edip tekrar dene.': {
    'tk': 'Internet baglanyşygy gurulyp bilinmedi. Baglanyşygyňy barlap, gaýtadan synanyş.',
    'ru': 'Не удалось подключиться к интернету. Проверьте соединение и попробуйте снова.',
    'en': 'Could not connect to the internet. Check your connection and try again.',
  },
  'AI yanıtı işlenemedi. Lütfen tekrar dene.': {
    'tk': 'AI jogaby işlenip bilinmedi. Gaýtadan synanyş.',
    'ru': 'Не удалось обработать ответ ИИ. Попробуйте снова.',
    'en': 'Could not process the AI response. Please try again.',
  },
  'AI sunucusuna ulaşılamadı. Biraz sonra tekrar dene.': {
    'tk': 'AI serwerine ýetip bolmady. Biraz soň gaýtadan synanyş.',
    'ru': 'Не удалось связаться с сервером ИИ. Попробуйте снова чуть позже.',
    'en': 'Could not reach the AI server. Try again a little later.',
  },
  'AI analizi şu anda yapılamadı. Lütfen tekrar dene.': {
    'tk': 'AI seljermesi häzir amala aşyrylyp bilinmedi. Gaýtadan synanyş.',
    'ru': 'Сейчас не удалось выполнить ИИ-анализ. Попробуйте снова.',
    'en': 'AI analysis could not be completed right now. Please try again.',
  },
  'AI sonuçları bilgilendirme amaçlı tahminlerdir; kesin ölçüm değildir.': {
    'tk': 'AI netijeleri maglumat üçin çaklamalardyr; anyk ölçeg däldir.',
    'ru': 'Результаты ИИ — ознакомительные оценки, а не точные измерения.',
    'en': 'AI results are informational estimates, not precise measurements.',
  },
};

/// Geçerli dile göre çeviri döndürür.
/// [key] sözlükteki Türkçe anahtar metindir. [args] ile {yer tutucu}
/// değerleri değiştirilir.
String tr(String key, [Map<String, String>? args]) {
  final entry = _strings[key];
  var text = entry == null
      ? key
      : (entry[appLanguage.value.name] ?? entry['tk'] ?? key);
  if (args != null) {
    for (final e in args.entries) {
      text = text.replaceAll('{${e.key}}', e.value);
    }
  }
  return text;
}

String _replaceArgs(String key, Map<String, String> args) {
  var text = tr(key);
  for (final e in args.entries) {
    text = text.replaceAll('{${e.key}}', e.value);
  }
  return text;
}

/// Veritabanında Türkçe kanonik olarak saklanan dinamik metinleri
/// (bildirim, puan hareketi vb.) geçerli dile çevirir.
String localizeStoredText(String input) {
  if (input.isEmpty) return input;
  if (_strings.containsKey(input)) return tr(input);

  final badge = RegExp(r'^Yeni rozet: (.+)$').firstMatch(input);
  if (badge != null) {
    return _replaceArgs('Yeni rozet: {rozet adı}', {
      'rozet adı': localizeStoredText(badge.group(1)!),
    });
  }

  final delivered = RegExp(r'^(.+) teslim edildi · (.+)$').firstMatch(input);
  if (delivered != null) {
    return _replaceArgs('{atık türü} teslim edildi · {ağırlık}', {
      'atık türü': localizeStoredText(delivered.group(1)!),
      'ağırlık': delivered.group(2)!,
    });
  }

  final claimed = RegExp(r'^(.+) ödülü alındı ×(\d+) · −(.+) puan$')
      .firstMatch(input);
  if (claimed != null) {
    return _replaceArgs('{ödül adı} ödülü alındı ×{adet} · −{puan} puan', {
      'ödül adı': localizeStoredText(claimed.group(1)!),
      'adet': claimed.group(2)!,
      'puan': claimed.group(3)!,
    });
  }

  final order = RegExp(r'^(.+) ×(\d+) · −(.+) puan · Sipariş: (.+)$')
      .firstMatch(input);
  if (order != null) {
    return _replaceArgs(
      '{ödül adı} ×{adet} · −{puan} puan · Sipariş: {tarih}',
      {
        'ödül adı': localizeStoredText(order.group(1)!),
        'adet': order.group(2)!,
        'puan': order.group(3)!,
        'tarih': order.group(4)!,
      },
    );
  }

  final multiNotif = RegExp(r'^Otomat teslimatı · (\d+) kalem · \+(.+) puan$')
      .firstMatch(input);
  if (multiNotif != null) {
    return _replaceArgs('Otomat teslimatı · {adet} kalem · +{puan} puan', {
      'adet': multiNotif.group(1)!,
      'puan': multiNotif.group(2)!,
    });
  }

  final notif = RegExp(r'^(.+) · (.+) · \+([\d.,\s\u00a0]+) puan$')
      .firstMatch(input);
  if (notif != null) {
    return _replaceArgs('{atık türü} · {ağırlık} · +{puan} puan', {
      'atık türü': localizeStoredText(notif.group(1)!),
      'ağırlık': notif.group(2)!,
      'puan': notif.group(3)!,
    });
  }

  final multiDelivered = RegExp(r'^Otomat teslimatı · (\d+) kalem · (.+)$')
      .firstMatch(input);
  if (multiDelivered != null) {
    return _replaceArgs('Otomat teslimatı · {adet} kalem · {ağırlık}', {
      'adet': multiDelivered.group(1)!,
      'ağırlık': multiDelivered.group(2)!,
    });
  }

  return input;
}
