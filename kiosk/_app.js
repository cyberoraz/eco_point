(function(){
  "use strict";

  var RATES = { plastic: 100, paper: 80, cardboard: 60, metal: 120, glass: 50 };
var CO2_FACTORS = { plastic: 1.5, paper: 1.1, cardboard: 0.9, metal: 2.5, glass: 0.6 };
  var WEIGHT_RANGE = { plastic: [20, 60], paper: [30, 100], cardboard: [100, 400], metal: [15, 40], glass: [150, 450] };
  var PICK_WEIGHTS = { plastic: 30, paper: 25, cardboard: 18, metal: 14, glass: 13 };
  var ORDER = ['plastic', 'paper', 'cardboard', 'metal', 'glass'];
  var EMOJI = { plastic: '🧴', paper: '📄', cardboard: '📦', metal: '🥫', glass: '🍾' };

  var PRODUCT_SVG = {
    plastic: '<svg viewBox="0 0 64 64" fill="none"><defs><linearGradient id="pb1" x1="20" y1="18" x2="46" y2="58" gradientUnits="userSpaceOnUse"><stop stop-color="#F2FBFF"/><stop offset=".42" stop-color="#C7E9F8"/><stop offset=".78" stop-color="#9AD4EC"/><stop offset="1" stop-color="#6FB2D2"/></linearGradient></defs><rect x="26" y="6" width="12" height="8" rx="2.4" fill="#2E8CCB"/><rect x="26.8" y="7.4" width="10.4" height="1.1" rx=".5" fill="#7CC6F2"/><rect x="26.8" y="10.2" width="10.4" height="1.1" rx=".5" fill="#7CC6F2"/><path d="M27 14h10l2.6 5.4c.3.6.4 1.2.4 1.9V19H24v-2.7c0-.7.1-1.3.4-1.9L27 14z" fill="#DDF4FF" stroke="#89BCD5" stroke-width=".8"/><rect x="21.6" y="19" width="20.8" height="37" rx="6.6" fill="url(#pb1)" stroke="#7FB9D6" stroke-width="1"/><path d="M21.6 27.5h20.8" stroke="#FFFFFF" stroke-opacity=".55" stroke-width=".9"/><rect x="21.6" y="33" width="20.8" height="12.4" fill="#F8FDFF" fill-opacity=".82"/><path d="M27.6 38.2c1.8-2.4 3.7-2.8 5.4-1.3" stroke="#22C55E" stroke-width="1.5" stroke-linecap="round"/><path d="M33 36.9l.2 3.2M30.4 37.5l.1 2.6" stroke="#22C55E" stroke-width="1.1" stroke-linecap="round"/><rect x="22.6" y="46.4" width="18.8" height="1.7" rx=".8" fill="#D8EEF9" fill-opacity=".8"/><path d="M25.2 22v30.4" stroke="#FFFFFF" stroke-opacity=".75" stroke-width="2.2" stroke-linecap="round"/><path d="M38.8 23.6v25" stroke="#FFFFFF" stroke-opacity=".35" stroke-width="1.4" stroke-linecap="round"/></svg>',
    paper: '<svg viewBox="0 0 64 64" fill="none"><defs><linearGradient id="pp1" x1="9" y1="24" x2="54" y2="55" gradientUnits="userSpaceOnUse"><stop stop-color="#FFFFFF"/><stop offset=".6" stop-color="#EEF4F8"/><stop offset="1" stop-color="#CFDDE6"/></linearGradient></defs><path d="M12 47l5-22 33-7 6 6-5 22-33 7-6-6z" fill="#B9CAD6"/><path d="M9 44l6-23 34-6 5 6-6 23-34 6-5-6z" fill="url(#pp1)" stroke="#9FB4C2" stroke-width=".9"/><path d="M15 27l30-5M14 32l31-5M13 37l32-5" stroke="#BCCDD8" stroke-width="1.1"/><path d="M16 25l2 17M31 22l2 17M43 20l2 17" stroke="#D5E1E9" stroke-width=".8"/><path d="M18 40l24-4" stroke="#849CAB" stroke-width="1.2"/><path d="M19 36l14-2.4" stroke="#9DB2BF" stroke-width="1.6"/><path d="M19 33.4l19-3.2" stroke="#9DB2BF" stroke-width="1.2"/><path d="M20 30.8l11-1.9" stroke="#9DB2BF" stroke-width="1.2"/><path d="M10.5 43l5 5" stroke="#FFFFFF" stroke-opacity=".8" stroke-width="1.4"/></svg>',
    cardboard: '<svg viewBox="0 0 64 64" fill="none"><defs><linearGradient id="cb1" x1="8" y1="16" x2="56" y2="50" gradientUnits="userSpaceOnUse"><stop stop-color="#D9A66C"/><stop offset=".55" stop-color="#BE854B"/><stop offset="1" stop-color="#9A6533"/></linearGradient><linearGradient id="cb2" x1="16" y1="38" x2="50" y2="56" gradientUnits="userSpaceOnUse"><stop stop-color="#C08A50"/><stop offset="1" stop-color="#8E5C2C"/></linearGradient></defs><path d="M9 40l5-23 33-5 8 7-6 24-33 5-7-8z" fill="url(#cb1)" stroke="#7C5127" stroke-width=".9"/><path d="M14 17l33-5 8 7-33 5-8-7z" fill="#E0B47C" stroke="#8D6133" stroke-width=".8"/><path d="M22 24l33-5 2 3-33 5-2-3z" fill="#EFD3A9" fill-opacity=".65"/><path d="M9 40l7 8 33-5-1-4-32 4-7-8v5z" fill="url(#cb2)"/><path d="M11 41l6 6M14 40l6 6M17 39l6 6M20 38l6 6" stroke="#5F3D1D" stroke-width=".7" stroke-opacity=".55"/><path d="M41 18l-2 20" stroke="#F4DDBB" stroke-opacity=".7" stroke-width="3.2"/><path d="M39 25l-25 4" stroke="#F4DDBB" stroke-opacity=".55" stroke-width="2.4"/><path d="M28 21l-1 8" stroke="#7A4F27" stroke-width=".8" stroke-opacity=".5"/><circle cx="45" cy="38" r="4.4" stroke="#5F3D1D" stroke-opacity=".45" stroke-width=".8"/><path d="M43 38l1.4 1.4L47 36" stroke="#5F3D1D" stroke-opacity=".55" stroke-width="1"/></svg>',
    metal: '<svg viewBox="0 0 64 64" fill="none"><defs><linearGradient id="mt1" x1="12" y1="26" x2="30" y2="54" gradientUnits="userSpaceOnUse"><stop stop-color="#FDFEFF"/><stop offset=".35" stop-color="#D7E1E8"/><stop offset=".62" stop-color="#9FB3C1"/><stop offset=".84" stop-color="#DCE6ED"/><stop offset="1" stop-color="#7C93A3"/></linearGradient><linearGradient id="mt2" x1="34" y1="28" x2="52" y2="56" gradientUnits="userSpaceOnUse"><stop stop-color="#FFF4F4"/><stop offset=".34" stop-color="#E7B6B6"/><stop offset=".66" stop-color="#B25A5A"/><stop offset="1" stop-color="#7E3232"/></linearGradient></defs><rect x="13" y="25" width="17" height="28" rx="3.4" fill="url(#mt1)" stroke="#6E8797" stroke-width=".9"/><ellipse cx="21.5" cy="25.6" rx="8.5" ry="3" fill="#EAF1F6" stroke="#7D95A4" stroke-width=".8"/><ellipse cx="21.5" cy="25.6" rx="5.6" ry="1.8" fill="#B7C8D3"/><path d="M19.6 25.4h3.8" stroke="#5F7788" stroke-width="1.4" stroke-linecap="round"/><path d="M13.4 33h16.2v9.2H13.4z" fill="#C94B4B" fill-opacity=".82"/><path d="M16 35.4h11M16 38h7" stroke="#FFF" stroke-opacity=".55" stroke-width="1.1" stroke-linecap="round"/><path d="M16.3 28v22" stroke="#FFFFFF" stroke-opacity=".6" stroke-width="2.6" stroke-linecap="round"/><rect x="35" y="29" width="16" height="25" rx="3.2" fill="url(#mt2)" stroke="#7A4141" stroke-width=".9"/><ellipse cx="43" cy="29.6" rx="8" ry="2.9" fill="#F6E3E3" stroke="#8A4C4C" stroke-width=".8"/><ellipse cx="43" cy="29.6" rx="5.2" ry="1.7" fill="#C99B9B"/><path d="M41.2 29.4h3.6" stroke="#6E3B3B" stroke-width="1.3" stroke-linecap="round"/><path d="M35.4 36.2h15.2v8h-15.2z" fill="#F3F6F8" fill-opacity=".22"/><path d="M37.6 32v19" stroke="#FFFFFF" stroke-opacity=".5" stroke-width="2.2" stroke-linecap="round"/></svg>',
    glass: '<svg viewBox="0 0 64 64" fill="none"><defs><linearGradient id="gl1" x1="18" y1="14" x2="34" y2="58" gradientUnits="userSpaceOnUse"><stop stop-color="#EAFBF3"/><stop offset=".4" stop-color="#A8E6C6"/><stop offset=".72" stop-color="#4FAE7E"/><stop offset="1" stop-color="#23724E"/></linearGradient><linearGradient id="gl2" x1="36" y1="40" x2="56" y2="58" gradientUnits="userSpaceOnUse"><stop stop-color="#F0FCF6"/><stop offset=".5" stop-color="#9ADCB8"/><stop offset="1" stop-color="#2E7A55"/></linearGradient></defs><rect x="24.4" y="7" width="5.2" height="5" rx="1.2" fill="#B9E6CF" stroke="#65A98A" stroke-width=".7"/><path d="M25.4 12h3.2v7.2c0 1.6.6 2.4 2 3.6 1.5 1.3 2.2 2.7 2.2 4.7V56c0 1.6-1.2 2.8-2.8 2.8h-6c-1.6 0-2.8-1.2-2.8-2.8V27.5c0-2 .7-3.4 2.2-4.7 1.4-1.2 2-2 2-3.6V12z" fill="url(#gl1)" stroke="#4E9A76" stroke-width=".9"/><rect x="18.6" y="34.4" width="20" height="12" fill="#F7FDF9" fill-opacity=".78"/><path d="M22 38.6c2.2-1.6 4.2-1.4 5.6.2" stroke="#2E8B5D" stroke-width="1.2" stroke-linecap="round"/><path d="M23.4 42.2h10.4" stroke="#7FB79D" stroke-width="1" stroke-linecap="round"/><path d="M22.6 20v33" stroke="#FFFFFF" stroke-opacity=".55" stroke-width="1.8" stroke-linecap="round"/><path d="M35.6 42h16.8c1.4 0 2.4 1.1 2.4 2.4v8.8c0 2.2-1.8 4-4 4H37.2c-1.4 0-2.4-1.1-2.4-2.4v-11c0-1 .3-1.8.8-1.8z" fill="url(#gl2)" stroke="#3D8A66" stroke-width=".9"/><ellipse cx="44.4" cy="42" rx="9" ry="2.8" fill="#CDEEDD" stroke="#3D8A66" stroke-width=".8"/><ellipse cx="44.4" cy="42" rx="6.4" ry="1.8" fill="#7FC6A5"/><path d="M37.6 45v9" stroke="#FFFFFF" stroke-opacity=".45" stroke-width="1.6" stroke-linecap="round"/><path d="M34 55.4h18" stroke="#2C6E4E" stroke-opacity=".5" stroke-width=".9"/></svg>'
  };
  function productSvg(m){ return PRODUCT_SVG[m] || ''; }
  var MAT_NAME = {
    plastic: { tk: 'Plastmassa', ru: 'Пластик', en: 'Plastic' },
    paper: { tk: 'Kagyz', ru: 'Бумага', en: 'Paper' },
    cardboard: { tk: 'Karton', ru: 'Картон', en: 'Cardboard' },
    metal: { tk: 'Metal', ru: 'Металл', en: 'Metal' },
    glass: { tk: 'Aýna', ru: 'Стекло', en: 'Glass' }
  };

  var I18N = {
    tk: {
      appTitle: 'EcoCollect Otomat',
      appTagline: 'Galyndy taşla, bal gazan!',
      insertTitle: 'Galyndyňyzy şu ýere goýuň',
      insertHint: 'Analiz we agram awtomatik kesgitlenýär',
      tapPill: 'Galyndy goýmak üçin basyň',
      shelfTitle: 'Gaýtadan işleýän önümler',
      shelfHint: 'Süýräp goýuň ýa-da basyň',
      analyzing: 'Analiz edilýär…',
      analyzingSub: 'Görnüşi we agramy kesgitlenýär',
      detected: '{material} kesgitlendi',
      itemsTitle: 'Goşulan galyndylar',
      empty: 'Entek galyndy goşulmady. Ýokardaky ýere galyndy goýuň.',
      totalWeight: 'Jemi agram',
      totalPoints: 'Jemi bal',
      confirm: 'Tassykla we QR kody görkez',
      clear: 'Arassala',
      receiptTitle: 'Tabşyryş tassyklandy!',
      receiptSubtitle: 'QR kody EcoPoint programmasynda okadyňyz',
      qrNote: 'Bu QR kod bir gezek okatmak üçin niýetlenen. EcoPoint programmasynda «QR kody oka» düwmesi bilen okadyňyz.',
      newTx: 'Täze tabşyryş',
      demoTitle: 'Demo: haýsy material goşulsyn?',
      demoHint: 'Uzak basyp saýlap bolýar. Adaty basmak tötänleýin material goşýar.',
      cancel: 'Ýatyr',
      itemCount: '{n} sany',
      txId: 'Amalyň belgisi',
      scanAgainNote: 'QR kod diňe bir gezek hasaba alynýar.',
      hatchLabel: 'GALYNDY GIRIZIŞÝY',
      hatchModel: 'EC-01 · SENSORLY GALYNDY STANSIÝASY',
      flapText: 'GOÝUŇ',
      scaleLabel: 'AGRAM SENSORY',
      scaleStable: 'STABIL',
      scaleIdle: 'PASSIV',
      camReady: 'Kamera taýýar',
      camScanning: '{material} · {n}%',
      statusOnline: 'Ulgam onlaýn',
      statusBin: 'Guty 34% doldurylan',
      statusReady: 'Taraýjy taýýar',
      statusOnlineShort: '● ONLAÝN',
      receiptBrand: 'ECOPOINT RECYCLING',
  co2Label: 'CO₂ tygşytlamasy',
  receiptThanks: 'Sag boluň! Tebigat siziň bilen has arassa.',
    },
    ru: {
      appTitle: 'EcoCollect Автомат',
      appTagline: 'Сдай вторсырьё — получай баллы!',
      insertTitle: 'Положите вторсырьё сюда',
      insertHint: 'Анализ и взвешивание происходят автоматически',
      tapPill: 'Нажмите, чтобы добавить предмет',
      shelfTitle: 'Перерабатываемые предметы',
      shelfHint: 'Перетащите сюда или нажмите',
      analyzing: 'Анализ…',
      analyzingSub: 'Определяем тип и вес',
      detected: 'Определено: {material}',
      itemsTitle: 'Добавленное сырьё',
      empty: 'Пока ничего не добавлено. Положите предмет в область выше.',
      totalWeight: 'Общий вес',
      totalPoints: 'Всего баллов',
      confirm: 'Подтвердить и показать QR-код',
      clear: 'Очистить',
      receiptTitle: 'Сдача подтверждена!',
      receiptSubtitle: 'Отсканируйте QR-код в приложении EcoPoint',
      qrNote: 'QR-код предназначен для однократного сканирования. Отсканируйте его в EcoPoint кнопкой «Сканировать QR».',
      newTx: 'Новая операция',
      demoTitle: 'Демо: какой материал добавить?',
      demoHint: 'Долгое нажатие открывает выбор. Обычное нажатие добавляет случайный материал.',
      cancel: 'Отмена',
      itemCount: '{n} шт.',
      txId: 'Номер операции',
      scanAgainNote: 'QR-код засчитывается только один раз.',
      hatchLabel: 'ОТСЕК ПРИЁМА',
      hatchModel: 'EC-01 · СТАНЦИЯ СОРТИРОВКИ',
      flapText: 'ВСТАВЬТЕ',
      scaleLabel: 'ДАТЧИК ВЕСА',
      scaleStable: 'СТАБИЛЬНО',
      scaleIdle: 'ПАССИВЕН',
      camReady: 'Камера готова',
      camScanning: '{material} · {n}%',
      statusOnline: 'Система онлайн',
      statusBin: 'Бак заполнен на 34%',
      statusReady: 'Сканер готов',
      statusOnlineShort: '● ОНЛАЙН',
      receiptBrand: 'ECOPOINT RECYCLING',
  co2Label: 'Экономия CO₂',
  receiptThanks: 'Спасибо! Природа чище вместе с вами.',
    },
    en: {
      appTitle: 'EcoCollect Kiosk',
      appTagline: 'Recycle and earn points!',
      insertTitle: 'Place your recyclables here',
      insertHint: 'Analysis and weighing happen automatically',
      tapPill: 'Tap to add an item',
      shelfTitle: 'Recyclable items',
      shelfHint: 'Drag one here or tap it',
      analyzing: 'Analyzing…',
      analyzingSub: 'Detecting type and weight',
      detected: 'Detected: {material}',
      itemsTitle: 'Added recyclables',
      empty: 'Nothing added yet. Place an item in the area above.',
      totalWeight: 'Total weight',
      totalPoints: 'Total points',
      confirm: 'Confirm and show QR code',
      clear: 'Clear',
      receiptTitle: 'Drop-off confirmed!',
      receiptSubtitle: 'Scan the QR code in the EcoPoint app',
      qrNote: 'This QR code is meant to be scanned once. Scan it in EcoPoint using the "Scan QR" button.',
      newTx: 'New transaction',
      demoTitle: 'Demo: which material to add?',
      demoHint: 'Long-press to choose. A normal tap adds a random material.',
      cancel: 'Cancel',
      itemCount: '{n} pcs',
      txId: 'Transaction ID',
      scanAgainNote: 'The QR code is credited only once.',
      hatchLabel: 'RECYCLING INLET',
      hatchModel: 'EC-01 · SENSOR RECYCLING STATION',
      flapText: 'INSERT',
      scaleLabel: 'WEIGHT SENSOR',
      scaleStable: 'STABLE',
      scaleIdle: 'IDLE',
      camReady: 'Camera ready',
      camScanning: '{material} · {n}%',
      statusOnline: 'System online',
      statusBin: 'Bin 34% full',
      statusReady: 'Scanner ready',
      statusOnlineShort: '● ONLINE',
      receiptBrand: 'ECOPOINT RECYCLING',
  co2Label: 'CO₂ saved',
  receiptThanks: 'Thank you! Nature is cleaner with you.',
    }
  };

  var lang = 'tk';
  try { var saved = localStorage.getItem('kiosk_lang'); if (saved && I18N[saved]) lang = saved; } catch(e){}

  var state = {
    items: {},       // material -> {count, grams}
    busy: false,
    tx: null
  };

  var $ = function(id){ return document.getElementById(id); };
  var toastTimer = null;
  var analyzeTimer = null;
  var scanPctTimer = null;
  var pendingMaterial = null;

  function t(key, args){
    var s = (I18N[lang] && I18N[lang][key]) || I18N.tk[key] || key;
    if (args) { Object.keys(args).forEach(function(k){ s = s.replace('{'+k+'}', args[k]); }); }
    return s;
  }
  function matName(m){ return (MAT_NAME[m] && MAT_NAME[m][lang]) || m; }
  function sep(){ return lang === 'en' ? '.' : ','; }
  function formatKg(grams){
    var kg = grams / 1000;
    return kg.toFixed(2).replace('.', sep()) + ' kg';
  }
  function formatPoints(n){ return String(n); }
  function linePoints(m, grams){ return Math.round(grams * RATES[m] / 1000); }
  function randInt(a, b){ return Math.floor(Math.random() * (b - a + 1)) + a; }
  function pickRandomMaterial(){
    var total = 0, k;
    for (k in PICK_WEIGHTS) total += PICK_WEIGHTS[k];
    var r = Math.random() * total;
    for (k of ORDER){ r -= PICK_WEIGHTS[k]; if (r <= 0) return k; }
    return 'plastic';
  }
  function uuid(){
    if (window.crypto && crypto.randomUUID) return crypto.randomUUID();
    return 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replace(/[xy]/g, function(c){
      var r = Math.random() * 16 | 0, v = c === 'x' ? r : (r & 0x3 | 0x8);
      return v.toString(16);
    });
  }
  function totals(){
    var totalGrams = 0, totalPoints = 0, totalCount = 0;
    ORDER.forEach(function(m){
      var it = state.items[m];
      if (it && it.count > 0){
        totalGrams += it.grams;
        totalPoints += linePoints(m, it.grams);
        totalCount += it.count;
      }
    });
    return { grams: totalGrams, points: totalPoints, count: totalCount };
  }

  /* ---------------- Rendering ---------------- */
  function applyStaticTexts(){
    document.documentElement.lang = lang;
    $('appTitle').textContent = t('appTitle');
    $('appTagline').textContent = t('appTagline');
    $('insertTitle').textContent = t('insertTitle');
    $('insertHint').textContent = t('insertHint');
    $('tapPill').textContent = t('tapPill');
    $('scanTitle').textContent = t('analyzing');
    $('scanSub').textContent = t('analyzingSub');
    $('itemsTitle').textContent = t('itemsTitle');
    $('totalWeightLabel').textContent = t('totalWeight');
    $('totalPointsLabel').textContent = t('totalPoints');
    $('confirmText').textContent = t('confirm');
    $('qrNote').textContent = t('qrNote');
    $('receiptTitle').textContent = t('receiptTitle');
    $('receiptSubtitle').textContent = t('receiptSubtitle');
    $('heroLabel').textContent = t('totalPoints');
    $('sumWeightLabel').textContent = t('totalWeight');
    $('newTxText').textContent = t('newTx');
    $('demoTitle').textContent = t('demoTitle');
    $('demoHint').textContent = t('demoHint');
    $('demoCancel').textContent = t('cancel');
    $('shelfTitle').textContent = t('shelfTitle');
    $('shelfHint').textContent = t('shelfHint');
    $('hatchLabel').textContent = t('hatchLabel');
    $('hatchModel').textContent = t('hatchModel');
    $('flapText').textContent = t('flapText');
    $('scaleLabel').textContent = t('scaleLabel');
    $('scaleFootL').textContent = t('scaleIdle');
    $('statusOnline').textContent = t('statusOnline');
    $('statusBin').textContent = t('statusBin');
    $('screenStatusL').textContent = t('statusReady');
    $('screenStatusR').textContent = t('statusOnlineShort');
    $('receiptBrand').textContent = t('receiptBrand');
    $('co2Label').textContent = t('co2Label');
    $('thanksText').textContent = t('receiptThanks');
    if (!state.busy && !state.tx){
      $('scaleState').textContent = t('scaleStable');
      $('camLabel').textContent = t('camReady');
    }
    Array.prototype.forEach.call(document.querySelectorAll('#langSwitch button'), function(b){
      b.classList.toggle('active', b.getAttribute('data-lang') === lang);
    });
  }

  function renderItems(){
    var list = $('itemsList');
    var tot = totals();
    $('countBadge').textContent = String(tot.count);
    $('totalWeightVal').textContent = formatKg(tot.grams);
    $('totalPointsVal').textContent = formatPoints(tot.points);
    $('confirmBtn').disabled = tot.count === 0 || state.busy;
    $('clearBtn').style.display = tot.count > 0 ? 'block' : 'none';
    $('clearBtn').textContent = t('clear');

    list.innerHTML = '';
    if (tot.count === 0){
      var emp = document.createElement('div');
      emp.className = 'empty';
      emp.innerHTML = '<div class="e-ico">♻️</div><div></div>';
      emp.lastChild.textContent = t('empty');
      list.appendChild(emp);
      return;
    }
    ORDER.forEach(function(m){
      var it = state.items[m];
      if (!it || it.count === 0) return;
      var row = document.createElement('div');
      row.className = 'item-row';
      var pts = linePoints(m, it.grams);
      row.innerHTML =
        '<div class="item-thumb">'+productSvg(m)+'</div>'+
        '<div class="item-main">'+
          '<div class="item-name"><span class="nm"></span><span class="qty"></span></div>'+
          '<div class="item-meta"></div>'+
        '</div>'+
        '<div class="item-kg"></div>'+
        '<div class="item-pts"></div>'+
        '<button class="item-remove" type="button" aria-label="remove">−</button>';
      row.querySelector('.nm').textContent = matName(m);
      row.querySelector('.qty').textContent = ' ×' + it.count;
      row.querySelector('.item-meta').textContent = RATES[m] + ' / kg';
      row.querySelector('.item-kg').textContent = formatKg(it.grams);
      row.querySelector('.item-pts').textContent = '+' + formatPoints(pts);
      row.querySelector('.item-remove').addEventListener('click', function(ev){
        ev.stopPropagation();
        if (state.busy) return;
        removeMaterial(m);
      });
      list.appendChild(row);
    });
  }

  /* ---------------- Product shelf (drag & drop) ---------------- */
  var suppressClick = false;
  var pointerDrag = null;

  function renderShelfLabels(){
    Array.prototype.forEach.call(document.querySelectorAll('#productShelf .product-tile'), function(tile){
      var m = tile.getAttribute('data-material');
      tile.querySelector('.pt-name').textContent = matName(m);
      tile.querySelector('.pt-rate').textContent = RATES[m] + ' / kg';
      tile.setAttribute('aria-label', matName(m) + ' — ' + RATES[m] + ' / kg');
    });
  }

  function buildShelf(){
    var shelf = $('productShelf');
    shelf.innerHTML = '';
    ORDER.forEach(function(m){
      var tile = document.createElement('button');
      tile.type = 'button';
      tile.className = 'product-tile';
      tile.draggable = true;
      tile.setAttribute('data-material', m);
      tile.innerHTML = '<span class="pt-svg">' + productSvg(m) + '</span><span class="pt-name"></span><span class="pt-rate"></span>';

      tile.addEventListener('dragstart', function(ev){
        if (state.busy || state.tx) { ev.preventDefault(); return; }
        ev.dataTransfer.setData('text/plain', m);
        ev.dataTransfer.effectAllowed = 'copy';
        tile.classList.add('dragging');
      });
      tile.addEventListener('dragend', function(){
        tile.classList.remove('dragging');
        $('insertZone').classList.remove('dragover');
      });
      tile.addEventListener('click', function(){
        if (suppressClick){ suppressClick = false; return; }
        insertMaterial(m);
      });
      tile.addEventListener('pointerdown', function(ev){ startPointerDrag(ev, tile, m); });
      tile.addEventListener('pointermove', movePointerDrag);
      tile.addEventListener('pointerup', endPointerDrag);
      tile.addEventListener('pointercancel', cancelPointerDrag);

      shelf.appendChild(tile);
    });
    renderShelfLabels();
  }

  function isInsideZone(x, y){
    var r = $('insertZone').getBoundingClientRect();
    return x >= r.left && x <= r.right && y >= r.top && y <= r.bottom;
  }

  function startPointerDrag(ev, tile, m){
    if (ev.pointerType === 'mouse' || state.busy || state.tx) return;
    ev.preventDefault();
    var r = tile.getBoundingClientRect();
    var ghost = tile.cloneNode(true);
    ghost.classList.add('product-ghost');
    ghost.classList.remove('dragging');
    ghost.style.width = r.width + 'px';
    ghost.style.height = r.height + 'px';
    ghost.style.left = (ev.clientX - r.width / 2) + 'px';
    ghost.style.top = (ev.clientY - r.height / 2) + 'px';
    document.body.appendChild(ghost);
    pointerDrag = { material: m, ghost: ghost, pointerId: ev.pointerId, moved: false, startX: ev.clientX, startY: ev.clientY };
    try { tile.setPointerCapture(ev.pointerId); } catch (err) {}
  }

  function movePointerDrag(ev){
    if (!pointerDrag || ev.pointerId !== pointerDrag.pointerId) return;
    ev.preventDefault();
    if (Math.abs(ev.clientX - pointerDrag.startX) > 6 || Math.abs(ev.clientY - pointerDrag.startY) > 6) {
      pointerDrag.moved = true;
    }
    var g = pointerDrag.ghost;
    g.style.left = (ev.clientX - g.offsetWidth / 2) + 'px';
    g.style.top = (ev.clientY - g.offsetHeight / 2) + 'px';
    $('insertZone').classList.toggle('dragover', isInsideZone(ev.clientX, ev.clientY));
  }

  function endPointerDrag(ev){
    if (!pointerDrag || ev.pointerId !== pointerDrag.pointerId) return;
    var drag = pointerDrag;
    pointerDrag = null;
    drag.ghost.remove();
    $('insertZone').classList.remove('dragover');
    if (drag.moved){
      suppressClick = true;
      setTimeout(function(){ suppressClick = false; }, 400);
      if (isInsideZone(ev.clientX, ev.clientY)) insertMaterial(drag.material);
    }
  }

  function cancelPointerDrag(ev){
    if (!pointerDrag || ev.pointerId !== pointerDrag.pointerId) return;
    pointerDrag.ghost.remove();
    pointerDrag = null;
    $('insertZone').classList.remove('dragover');
  }

  function render(){
    applyStaticTexts();
    renderShelfLabels();
    renderItems();
  }

  /* ---------------- Actions ---------------- */
  var audioCtx = null;
  function ac(){
    if (!audioCtx){
      try { audioCtx = new (window.AudioContext || window.webkitAudioContext)(); } catch(e){ audioCtx = null; }
    }
    if (audioCtx && audioCtx.state === 'suspended'){ audioCtx.resume(); }
    return audioCtx;
  }
  function tone(freq, dur, type, vol, delay){
    var ctx = ac(); if (!ctx) return;
    var t0 = ctx.currentTime + (delay || 0);
    var o = ctx.createOscillator(), g = ctx.createGain();
    o.type = type || 'sine';
    o.frequency.setValueAtTime(freq, t0);
    g.gain.setValueAtTime(0.0001, t0);
    g.gain.exponentialRampToValueAtTime(vol || 0.04, t0 + 0.012);
    g.gain.exponentialRampToValueAtTime(0.0001, t0 + dur);
    o.connect(g); g.connect(ctx.destination);
    o.start(t0); o.stop(t0 + dur + 0.03);
  }
  function soundInsert(){ tone(150,.08,'square',.035); tone(230,.07,'square',.025,.07); }
  function soundScan(){ tone(1100,.05,'sine',.03); tone(1520,.07,'sine',.025,.09); }
  function soundPrint(){ for (var i=0;i<7;i++){ tone(115 + i*17,.05,'sawtooth',.016,i*0.055); } }
  function scaleText(grams){
    return (grams/1000).toFixed(3).replace('.', sep()) + '<small>kg</small>';
  }

  function showToast(m, grams){
    var el = $('toast');
    $('toastEmoji').innerHTML = productSvg(m);
    $('toastText').textContent = t('detected', { material: matName(m) });
    $('toastPts').textContent = formatKg(grams) + ' · +' + linePoints(m, grams);
    el.classList.add('show');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(function(){ el.classList.remove('show'); }, 2100);
  }

  function insertMaterial(m){
    if (state.busy || state.tx) return;
    state.busy = true;
    var zone = $('insertZone');
    zone.classList.add('scanning', 'open');
    $('scanEmoji').innerHTML = productSvg(m);
    $('dropProduct').innerHTML = productSvg(m);
    $('dropProduct').classList.remove('dropIn');
    void $('dropProduct').offsetWidth;
    $('dropProduct').classList.add('dropIn');
    $('scaleVal').innerHTML = '---<small>kg</small>';
    $('scaleState').textContent = t('analyzing');
    $('camLabel').textContent = t('analyzing');
    $('confirmBtn').disabled = true;
    soundInsert();
    var pct = 0;
    clearInterval(scanPctTimer);
    scanPctTimer = setInterval(function(){
      pct = Math.min(98, pct + randInt(9, 22));
      $('camLabel').textContent = t('camScanning', { material: matName(m), n: pct });
    }, 130);
    clearTimeout(analyzeTimer);
    analyzeTimer = setTimeout(function(){
      clearInterval(scanPctTimer);
      var range = WEIGHT_RANGE[m];
      var grams = randInt(range[0], range[1]);
      var cur = state.items[m] || { count: 0, grams: 0 };
      cur.count += 1;
      cur.grams += grams;
      state.items[m] = cur;
      state.busy = false;
      zone.classList.remove('scanning');
      setTimeout(function(){ zone.classList.remove('open'); }, 380);
      $('scaleVal').innerHTML = scaleText(grams);
      $('scaleState').textContent = t('scaleStable');
      $('camLabel').textContent = t('camReady');
      soundScan();
      showToast(m, grams);
      render();
    }, 1150);
  }

  function removeMaterial(m){
    var it = state.items[m];
    if (!it) return;
    // remove the most recently added average chunk: simple decrement by one item,
    // reducing grams proportionally to the last unit if known is not stored; remove one unit's average.
    if (it.count <= 1){
      delete state.items[m];
    } else {
      var avg = Math.round(it.grams / it.count);
      it.count -= 1;
      it.grams = Math.max(0, it.grams - avg);
    }
    render();
  }

  function clearAll(){
    if (state.busy) return;
    state.items = {};
    render();
  }

  function confirmTransaction(){
    if (state.busy) return;
    var tot = totals();
    if (tot.count === 0) return;
    var items = [];
    ORDER.forEach(function(m){
      var it = state.items[m];
      if (it && it.count > 0){
        items.push({
          materialType: m,
          weightGrams: it.grams,
          points: linePoints(m, it.grams)
        });
      }
    });
    var totalPoints = items.reduce(function(s, i){ return s + i.points; }, 0);
    var totalWeight = items.reduce(function(s, i){ return s + i.weightGrams; }, 0);
    var tx = {
      version: 2,
      type: 'collection_receipt',
      transactionId: uuid(),
      points: totalPoints,
      createdAt: new Date().toISOString(),
      items: items
    };
    state.tx = tx;
    drawQR(tx);
    renderReceipt(tx, totalWeight, totalPoints);
    $('stage').style.display = 'none';
    $('receiptWrap').classList.add('show');
    $('receiptWrap').classList.remove('printing');
    void $('receiptWrap').offsetWidth;
    $('receiptWrap').classList.add('printing');
    $('scaleVal').innerHTML = '0.000<small>kg</small>';
    $('scaleState').textContent = t('scaleIdle');
    $('camLabel').textContent = t('camReady');
    soundPrint();
  }

  function renderReceipt(tx, totalWeight, totalPoints){
    $('heroPoints').textContent = '+' + formatPoints(totalPoints);
    $('sumWeightVal').textContent = formatKg(totalWeight);
    var co2 = 0;
    tx.items.forEach(function(it){ co2 += (it.weightGrams / 1000) * (CO2_FACTORS[it.materialType] || 0); });
    $('co2Val').textContent = '~' + co2.toFixed(2).replace('.', sep()) + ' kg';
    $('txId').textContent = t('txId') + ': ' + tx.transactionId;
    var wrap = $('summaryRows');
    wrap.innerHTML = '';
    tx.items.forEach(function(it){
      var row = document.createElement('div');
      row.className = 'sum-row';
      row.innerHTML = '<span class="s-emoji"></span><span class="s-name"></span><span class="s-kg"></span><span class="s-pts"></span>';
      row.querySelector('.s-emoji').innerHTML = productSvg(it.materialType);
      row.querySelector('.s-name').textContent = matName(it.materialType);
      row.querySelector('.s-kg').textContent = formatKg(it.weightGrams);
      row.querySelector('.s-pts').textContent = '+' + formatPoints(it.points);
      wrap.appendChild(row);
    });
  }

  function drawQR(tx){
    var canvas = $('qrCanvas');
    var text = JSON.stringify(tx);
    var qr = qrcode(0, 'M');
    qr.addData(text);
    qr.make();
    var n = qr.getModuleCount();
    var quiet = 4;
    var cells = n + quiet * 2;
    var scale = Math.max(6, Math.round(1400 / cells));
    canvas.width = cells * scale;
    canvas.height = cells * scale;
    var ctx = canvas.getContext('2d');
    ctx.fillStyle = '#FFFFFF';
    ctx.fillRect(0, 0, canvas.width, canvas.height);
    ctx.fillStyle = '#0B2540';
    for (var r = 0; r < n; r++){
      for (var c = 0; c < n; c++){
        if (qr.isDark(r, c)){
          ctx.fillRect((c + quiet) * scale, (r + quiet) * scale, scale, scale);
        }
      }
    }
  }

  function resetTransaction(){
    state.tx = null;
    state.items = {};
    state.busy = false;
    $('receiptWrap').classList.remove('show', 'printing');
    $('stage').style.display = '';
    $('scaleVal').innerHTML = '0.000<small>kg</small>';
    $('scaleState').textContent = t('scaleIdle');
    $('camLabel').textContent = t('camReady');
    render();
  }

  /* ---------------- Demo selector (long press) ---------------- */
  function openDemo(){
    var grid = $('demoGrid');
    grid.innerHTML = '';
    ORDER.forEach(function(m){
      var b = document.createElement('button');
      b.type = 'button';
      b.className = 'demo-btn';
      b.innerHTML = '<span class="d-emoji">' + productSvg(m) + '</span><span class="nm"></span><small></small>';
      b.querySelector('.nm').textContent = matName(m);
      b.querySelector('small').textContent = RATES[m] + ' / kg';
      b.addEventListener('click', function(){
        closeDemo();
        pendingMaterial = m;
        // slight delay so modal closing animation is not seen; then insert
        setTimeout(function(){ insertMaterial(m); pendingMaterial = null; }, 120);
      });
      grid.appendChild(b);
    });
    $('demoBackdrop').classList.add('show');
  }
  function closeDemo(){ $('demoBackdrop').classList.remove('show'); }

  /* ---------------- Events ---------------- */
  var pressTimer = null;
  var longPressed = false;
  var zone = $('insertZone');

  function cancelPress(){ clearTimeout(pressTimer); pressTimer = null; }

  zone.addEventListener('pointerdown', function(ev){
    if (state.busy || state.tx) return;
    longPressed = false;
    cancelPress();
    pressTimer = setTimeout(function(){
      longPressed = true;
      openDemo();
    }, 620);
  });
  zone.addEventListener('pointerup', function(){
    cancelPress();
    if (longPressed){ longPressed = false; return; }
    if (state.busy || state.tx) return;
    insertMaterial(pickRandomMaterial());
  });
  zone.addEventListener('pointerleave', cancelPress);
  zone.addEventListener('pointercancel', cancelPress);
  zone.addEventListener('contextmenu', function(ev){
    ev.preventDefault();
    if (!state.busy && !state.tx) openDemo();
  });
  zone.addEventListener('keydown', function(ev){
    if (ev.key === 'Enter' || ev.key === ' '){
      ev.preventDefault();
      if (!state.busy && !state.tx) insertMaterial(pickRandomMaterial());
    }
  });

  // desktop drag & drop from the product shelf
  zone.addEventListener('dragover', function(ev){
    if (state.busy || state.tx) return;
    ev.preventDefault();
    ev.dataTransfer.dropEffect = 'copy';
    zone.classList.add('dragover');
  });
  zone.addEventListener('dragleave', function(ev){
    if (!zone.contains(ev.relatedTarget)) zone.classList.remove('dragover');
  });
  zone.addEventListener('drop', function(ev){
    ev.preventDefault();
    zone.classList.remove('dragover');
    if (state.busy || state.tx) return;
    var m = ev.dataTransfer.getData('text/plain');
    if (ORDER.indexOf(m) >= 0) insertMaterial(m);
  });

  // keyboard shortcuts for demo (desktop): 1..5 select material, Esc closes modal
  document.addEventListener('keydown', function(ev){
    if (ev.key === 'Escape'){ closeDemo(); return; }
    if (state.tx) { if (ev.key === 'Enter') resetTransaction(); return; }
    if (state.busy) return;
    var idx = ['1','2','3','4','5'].indexOf(ev.key);
    if (idx >= 0){ insertMaterial(ORDER[idx]); }
  });

  $('confirmBtn').addEventListener('click', confirmTransaction);
  $('clearBtn').addEventListener('click', clearAll);
  $('newTxBtn').addEventListener('click', resetTransaction);
  $('demoCancel').addEventListener('click', closeDemo);
  $('demoBackdrop').addEventListener('click', function(ev){ if (ev.target === $('demoBackdrop')) closeDemo(); });
  Array.prototype.forEach.call(document.querySelectorAll('#langSwitch button'), function(b){
    b.addEventListener('click', function(){
      lang = b.getAttribute('data-lang');
      try { localStorage.setItem('kiosk_lang', lang); } catch(e){}
      if (state.tx) { renderReceipt(state.tx, state.tx.items.reduce(function(s,i){return s+i.weightGrams;},0), state.tx.points); }
      render();
    });
  });

  // prevent pinch zoom / double-tap zoom on kiosk
  document.addEventListener('gesturestart', function(e){ e.preventDefault(); });

  render();

  buildShelf();

  if (location.hash === '#debug') {
    setTimeout(function(){
      var z = document.querySelector('.zone');
      var st = document.querySelector('.stage');
      var ic = document.querySelector('.items-card');
      var dbg = document.createElement('pre');
      dbg.id = 'debugBox';
      dbg.textContent = JSON.stringify({
        inner: window.innerWidth,
        docScroll: document.documentElement.scrollWidth,
        bodyScroll: document.body.scrollWidth,
        stage: st.getBoundingClientRect().width,
        zone: z.getBoundingClientRect().width,
        items: ic.getBoundingClientRect().width,
        header: document.querySelector('header').getBoundingClientRect().width,
        lang: document.getElementById('langSwitch').getBoundingClientRect().width,
        brand: document.querySelector('.brand').getBoundingClientRect().width
      });
      document.body.appendChild(dbg);
    }, 50);
  }

  // Automated preview helper: open otomat.html#test to render a sample receipt.
  if (location.hash === '#test') {
    state.items = {
      plastic: { count: 2, grams: 120 },
      paper: { count: 1, grams: 80 },
      cardboard: { count: 1, grams: 250 },
      metal: { count: 1, grams: 30 },
      glass: { count: 1, grams: 300 }
    };
    confirmTransaction();
    var dbg = document.createElement('pre');
    dbg.id = 'debugTx';
    dbg.style.display = 'none';
    dbg.textContent = JSON.stringify(state.tx);
    document.body.appendChild(dbg);
  }
// Automated drag helper: open otomat.html#dragtest to simulate dropping glass.
  if (location.hash === '#dragtest') {
    setTimeout(function(){
      var dt = new DataTransfer();
      dt.setData('text/plain', 'glass');
      var z = $('insertZone');
      z.dispatchEvent(new DragEvent('dragover', { bubbles: true, cancelable: true, dataTransfer: dt }));
      z.dispatchEvent(new DragEvent('drop', { bubbles: true, cancelable: true, dataTransfer: dt }));
      setTimeout(function(){
        var pre = document.createElement('pre');
        pre.id = 'debugDrag';
        pre.textContent = JSON.stringify({
          glass: state.items.glass || null,
          busy: state.busy,
          count: totals().count,
          points: totals().points,
          dragover: z.classList.contains('dragover')
        });
        document.body.appendChild(pre);
      }, 1500);
    }, 150);
  }
// Automated scan helper: open otomat.html#scantest to show the insertion animation.
  if (location.hash === '#scantest') {
    setTimeout(function(){ insertMaterial('paper'); }, 120);
  }
// Automated touch-drag helper: open otomat.html#pointertest to simulate dragging plastic.
  if (location.hash === '#pointertest') {
    setTimeout(function(){
      var tile = document.querySelector('#productShelf .product-tile');
      var zr = $('insertZone').getBoundingClientRect();
      var tr = tile.getBoundingClientRect();
      var opts = { bubbles: true, cancelable: true, pointerId: 7, pointerType: 'touch', isPrimary: true };
      tile.dispatchEvent(new PointerEvent('pointerdown', Object.assign({}, opts, { clientX: tr.left + tr.width / 2, clientY: tr.top + tr.height / 2 })));
      tile.dispatchEvent(new PointerEvent('pointermove', Object.assign({}, opts, { clientX: zr.left + zr.width / 2, clientY: zr.top + zr.height / 2 })));
      tile.dispatchEvent(new PointerEvent('pointerup', Object.assign({}, opts, { clientX: zr.left + zr.width / 2, clientY: zr.top + zr.height / 2 })));
      setTimeout(function(){
        var pre = document.createElement('pre');
        pre.id = 'debugPointer';
        pre.textContent = JSON.stringify({
          plastic: state.items.plastic || null,
          busy: state.busy,
          count: totals().count,
          ghostLeft: document.querySelectorAll('.product-ghost').length
        });
        document.body.appendChild(pre);
      }, 1500);
    }, 150);
  }
})();
