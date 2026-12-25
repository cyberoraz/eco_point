import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:ecopoint/core/ai/ai_prompt.dart';
import 'package:ecopoint/core/ai/ai_settings_store.dart';
import 'package:ecopoint/core/ai/ai_vision_service.dart';
import 'package:ecopoint/core/ai/waste_analysis.dart';
import 'package:ecopoint/core/config/ai_config.dart';
import 'package:ecopoint/core/l10n/app_strings.dart';
import 'package:ecopoint/core/theme/app_theme.dart';
import 'package:ecopoint/core/utils/formatters.dart';
import 'package:ecopoint/presentation/ai_camera/ai_camera_cubit.dart';
import 'package:ecopoint/presentation/ai_camera/ai_result_view.dart';
import 'package:ecopoint/presentation/ai_camera/ai_settings_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _sampleJson = '''
{
  "summary": "A plastic bottle and a banana peel were detected.",
  "objects": [
    {
      "name": "Plastic bottle",
      "material": "Plastic",
      "decomposition_years": 450,
      "damage_score": 8,
      "damage": "Pollutes soil and water for centuries.",
      "advice": "Put it in the recycling bin.",
      "box": {"x": 0.1, "y": 0.2, "w": 0.3, "h": 0.4}
    },
    {
      "name": "Banana peel",
      "material": "Organic",
      "decomposition_years": 0.5,
      "damage_score": 2,
      "damage": "Decomposes quickly and causes little harm.",
      "advice": "Use it for compost.",
      "box": {"x": 0.55, "y": 0.55, "w": 0.2, "h": 0.2}
    }
  ]
}
''';

WasteAnalysis _fixtureAnalysis() => const WasteAnalysis(
  summary: 'A plastic bottle and a banana peel were detected. They harm nature differently.',
  items: [
    WasteItem(
      name: 'Plastic bottle',
      material: 'Plastic',
      decompositionYears: 450,
      damageScore: 8,
      damage: 'Pollutes soil and water for centuries.',
      advice: 'Put it in the recycling bin.',
      box: WasteBox(x: 0.1, y: 0.2, width: 0.3, height: 0.4),
    ),
    WasteItem(
      name: 'Banana peel',
      material: 'Organic',
      decompositionYears: 0.5,
      damageScore: 2,
      damage: 'Decomposes quickly and causes little harm.',
      advice: 'Use it for compost.',
      box: WasteBox(x: 0.55, y: 0.55, width: 0.2, height: 0.2),
    ),
  ],
);

Uint8List _bottleImageBytes() =>
    File('assets/images/reward_bottle.png').readAsBytesSync();

String? _header(http.Request request, String name) {
  for (final entry in request.headers.entries) {
    if (entry.key.toLowerCase() == name.toLowerCase()) return entry.value;
  }
  return null;
}

class _FakeAiService implements AiVisionService {
  _FakeAiService({this.result, this.error});

  final WasteAnalysis? result;
  final AiVisionException? error;
  int calls = 0;
  String? lastLanguageCode;
  String? lastMimeType;
  Uint8List? lastBytes;

  @override
  Future<WasteAnalysis> analyzeWaste({
    required Uint8List imageBytes,
    required String mimeType,
    required String languageCode,
  }) async {
    calls++;
    lastBytes = imageBytes;
    lastMimeType = mimeType;
    lastLanguageCode = languageCode;
    if (error != null) throw error!;
    return result!;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    appLanguage.value = AppLanguage.en;
  });

  tearDown(() {
    appLanguage.value = AppLanguage.tk;
  });

  // ---------------------------------------------------------------------------
  // Model / JSON ayrıştırma
  // ---------------------------------------------------------------------------

  group('WasteAnalysis.fromAiJson', () {
    test('düz JSON yanıtını ayrıştırır', () {
      final analysis = WasteAnalysis.fromAiJson(_sampleJson);

      expect(analysis.summary, contains('plastic bottle'));
      expect(analysis.items, hasLength(2));
      final bottle = analysis.items.first;
      expect(bottle.name, 'Plastic bottle');
      expect(bottle.material, 'Plastic');
      expect(bottle.decompositionYears, 450);
      expect(bottle.damageScore, 8);
      expect(bottle.damage, 'Pollutes soil and water for centuries.');
      expect(bottle.advice, 'Put it in the recycling bin.');
      expect(bottle.box, isNotNull);
      expect(bottle.box!.x, closeTo(0.1, 1e-9));
      expect(bottle.box!.width, closeTo(0.3, 1e-9));
      expect(bottle.box!.left, closeTo(0.1, 1e-9));
      expect(bottle.box!.top, closeTo(0.2, 1e-9));
      expect(bottle.box!.right, closeTo(0.4, 1e-9));
      expect(bottle.box!.bottom, closeTo(0.6, 1e-9));

      final peel = analysis.items[1];
      expect(peel.decompositionYears, 0.5);
      expect(peel.damageScore, 2);
    });

    test(
      'kod bloğu, ek metin, metin sayılar ve eksik alanlara toleranslıdır',
      () {
        const raw =
            'Here is the result:\n```json\n{"summary":"S","objects":['
            '{"name":"Bottle","decomposition_years":"about 450 years","damage_score":"7/10","damage":"D","advice":"A","box":{"left":0.1,"top":0.2,"width":0.3,"height":0.4}},'
            '{"name":"Bag","material":"Plastic","damage_score":12,"box":{"x":0.9,"y":0.9,"w":0.5,"h":0.5}},'
            '{"name":"Can","decomposition_years":-5,"damage_score":-3},'
            '{"name":""},'
            '{"name":"Item5"},{"name":"Item6"}'
            ']}\n```\nHope this helps!';
        final analysis = WasteAnalysis.fromAiJson(raw);

        expect(analysis.summary, 'S');
        expect(analysis.items, hasLength(WasteAnalysis.maxItems));
        expect(analysis.items.map((e) => e.name).toList(), [
          'Bottle',
          'Bag',
          'Can',
          'Item5',
          'Item6',
        ]);

        final bottle = analysis.items[0];
        expect(bottle.decompositionYears, 450);
        expect(bottle.damageScore, 7);
        // left/top/width/height biçimi desteklenir.
        expect(bottle.box!.left, closeTo(0.1, 1e-9));
        expect(bottle.box!.width, closeTo(0.3, 1e-9));

        final bag = analysis.items[1];
        expect(bag.damageScore, 10); // 12 → 10'a sınırlanır.
        expect(bag.decompositionYears, 1.0); // Eksik süre → 1 yıl.
        expect(bag.box!.left, closeTo(0.9, 1e-9));
        expect(bag.box!.right, closeTo(1.0, 1e-9)); // Görsel sınırına kırpılır.
        expect(bag.box!.width, closeTo(0.5, 1e-9)); // Ham genişlik korunur.

        final can = analysis.items[2];
        expect(can.damageScore, 1); // -3 → 1'e sınırlanır.
        expect(can.decompositionYears, 0.05); // -5 → 0.05'e sınırlanır.
        expect(can.box, isNull);
      },
    );

    test(
      'üst düzey liste, yalnızca özet ve boş nesne listesini kabul eder',
      () {
        final listAnalysis = WasteAnalysis.fromAiJson(
          '[{"name":"Can","decomposition_years":50,"damage_score":4}]',
        );
        expect(listAnalysis.summary, isEmpty);
        expect(listAnalysis.items.single.name, 'Can');

        final summaryOnly = WasteAnalysis.fromAiJson(
          '{"summary":"Only summary"}',
        );
        expect(summaryOnly.items, isEmpty);
        expect(summaryOnly.summary, 'Only summary');

        final noObjects = WasteAnalysis.fromAiJson(
          '{"summary":"Nothing found","objects":[]}',
        );
        expect(noObjects.items, isEmpty);
      },
    );

    test('geçersiz veya boş yanıtlarda FormatException fırlatır', () {
      expect(() => WasteAnalysis.fromAiJson(''), throwsFormatException);
      expect(() => WasteAnalysis.fromAiJson('not json'), throwsFormatException);
      expect(() => WasteAnalysis.fromAiJson('{}'), throwsFormatException);
      expect(
        () => WasteAnalysis.fromAiJson('{"foo": "bar"}'),
        throwsFormatException,
      );
      expect(
        () => WasteAnalysis.fromAiJson('```json\n{bad json}\n```'),
        throwsFormatException,
      );
    });

    test('geçersiz kutu (box) yok sayılır', () {
      expect(WasteBox.tryParse(null), isNull);
      expect(
        WasteBox.tryParse({'x': 'a', 'y': 0.1, 'w': 0.2, 'h': 0.2}),
        isNull,
      );
      expect(WasteBox.tryParse({'x': 0.5, 'y': 0.5, 'w': 0, 'h': 0.2}), isNull);
      expect(WasteBox.tryParse([0.1, 0.2, 0.3, 0.4])?.width, 0.3);
    });
  });

  // ---------------------------------------------------------------------------
  // Prompt
  // ---------------------------------------------------------------------------

  group('AI prompt', () {
    test('istenen dilde yazmayı söyler ve JSON şemasını içerir', () {
      final en = buildWasteAnalysisPrompt(languageCode: 'en');
      expect(en, contains('English'));
      expect(en, contains('decomposition_years'));
      expect(en, contains('damage_score'));
      expect(en, contains('"box"'));
      expect(en, contains('ONLY a valid JSON'));

      expect(buildWasteAnalysisPrompt(languageCode: 'ru'), contains('Russian'));
      expect(buildWasteAnalysisPrompt(languageCode: 'tk'), contains('Turkmen'));
      expect(buildWasteAnalysisPrompt(languageCode: 'xx'), contains('Turkmen'));
      expect(aiLanguageName('ru'), 'Russian');
    });
  });

  // ---------------------------------------------------------------------------
  // Sağlayıcı servisleri
  // ---------------------------------------------------------------------------

  group('GeminiVisionService', () {
    test('istek doğru kurulur, düşünme parçası atlanır ve yanıt ayrıştırılır', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'internal reasoning', 'thought': true},
                    {'text': '```json\n$_sampleJson\n```'},
                  ],
                },
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      final service = GeminiVisionService(apiKey: 'gem-key', client: client);
      final bytes = Uint8List.fromList([1, 2, 3, 4]);

      final result = await service.analyzeWaste(
        imageBytes: bytes,
        mimeType: 'image/jpeg',
        languageCode: 'en',
      );

      expect(
        captured.url.toString(),
        'https://generativelanguage.googleapis.com/v1beta/models/${AiConfig.geminiModel}:generateContent',
      );
      expect(captured.method, 'POST');
      expect(_header(captured, 'x-goog-api-key'), 'gem-key');
      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      final parts = ((body['contents'] as List).first as Map)['parts'] as List;
      final promptText = (parts[0] as Map)['text'] as String;
      expect(promptText, contains('English'));
      final inline = (parts[1] as Map)['inline_data'] as Map<String, dynamic>;
      expect(inline['mime_type'], 'image/jpeg');
      expect(inline['data'], base64Encode(bytes));
      final generation = body['generationConfig'] as Map<String, dynamic>;
      expect(generation['responseMimeType'], 'application/json');

      expect(
        result.summary,
        'A plastic bottle and a banana peel were detected.',
      );
      expect(result.items, hasLength(2));
      expect(result.items.first.decompositionYears, 450);
      expect(result.items.last.damageScore, 2);
    });

    test('HTTP hata kodlarını kullanıcı dostu türlere eşler', () async {
      Future<AiFailureKind?> kindFor(int status, String body) async {
        final service = GeminiVisionService(
          apiKey: 'k',
          client: MockClient(
            (_) async => http.Response(
              body,
              status,
              headers: {'content-type': 'application/json; charset=utf-8'},
            ),
          ),
        );
        try {
          await service.analyzeWaste(
            imageBytes: Uint8List(0),
            mimeType: 'image/jpeg',
            languageCode: 'en',
          );
          return null;
        } on AiVisionException catch (e) {
          return e.kind;
        }
      }

      expect(
        await kindFor(
          400,
          '{"error":{"message":"API key not valid. Please pass a valid API key."}}',
        ),
        AiFailureKind.invalidKey,
      );
      expect(await kindFor(401, '{"error":{}}'), AiFailureKind.invalidKey);
      expect(await kindFor(403, '{"error":{}}'), AiFailureKind.invalidKey);
      expect(
        await kindFor(429, '{"error":{"status":"RESOURCE_EXHAUSTED"}}'),
        AiFailureKind.quota,
      );
      expect(await kindFor(500, '{"error":{}}'), AiFailureKind.server);
      expect(
        await kindFor(400, '{"error":{"message":"bad image"}}'),
        AiFailureKind.badResponse,
      );
    });

    test('bozuk veya boş yanıtlarda badResponse fırlatır', () async {
      Future<AiFailureKind?> kindFor(String body) async {
        final service = GeminiVisionService(
          apiKey: 'k',
          client: MockClient((_) async => http.Response(body, 200)),
        );
        try {
          await service.analyzeWaste(
            imageBytes: Uint8List(0),
            mimeType: 'image/jpeg',
            languageCode: 'en',
          );
          return null;
        } on AiVisionException catch (e) {
          return e.kind;
        }
      }

      expect(await kindFor('<html>not json</html>'), AiFailureKind.badResponse);
      expect(await kindFor('{"candidates":[]}'), AiFailureKind.badResponse);
      expect(
        await kindFor(
          '{"candidates":[{"content":{"parts":[{"text":"not valid json"}]}}]}',
        ),
        AiFailureKind.badResponse,
      );
      expect(
        await kindFor('{"promptFeedback":{"blockReason":"SAFETY"}}'),
        AiFailureKind.badResponse,
      );
    });

    test('ağ hatasını network türüne eşler', () async {
      final service = GeminiVisionService(
        apiKey: 'k',
        client: MockClient((_) async {
          throw http.ClientException('no internet');
        }),
      );
      await expectLater(
        service.analyzeWaste(
          imageBytes: Uint8List(0),
          mimeType: 'image/jpeg',
          languageCode: 'en',
        ),
        throwsA(
          isA<AiVisionException>().having(
            (e) => e.kind,
            'kind',
            AiFailureKind.network,
          ),
        ),
      );
    });
  });

  group('OpenAiVisionService', () {
    test(
      'Bearer başlığı ve data URL ile istek atar, yanıtı ayrıştırır',
      () async {
        late http.Request captured;
        final client = MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode({
              'choices': [
                {
                  'message': {'role': 'assistant', 'content': _sampleJson},
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        });
        final service = OpenAiVisionService(apiKey: 'sk-test', client: client);
        final bytes = Uint8List.fromList([9, 8, 7]);

        final result = await service.analyzeWaste(
          imageBytes: bytes,
          mimeType: 'image/jpeg',
          languageCode: 'ru',
        );

        expect(
          captured.url.toString(),
          'https://api.openai.com/v1/chat/completions',
        );
        expect(_header(captured, 'authorization'), 'Bearer sk-test');
        final body = jsonDecode(captured.body) as Map<String, dynamic>;
        expect(body['model'], AiConfig.openAiModel);
        expect(body['response_format'], {'type': 'json_object'});
        final messages = body['messages'] as List;
        final userContent = (messages[1] as Map)['content'] as List;
        final promptText = (userContent[0] as Map)['text'] as String;
        expect(promptText, contains('Russian'));
        final imageUrl =
            ((userContent[1] as Map)['image_url'] as Map)['url'] as String;
        expect(imageUrl, 'data:image/jpeg;base64,${base64Encode(bytes)}');

        expect(result.items, hasLength(2));
        expect(result.items.last.name, 'Banana peel');
      },
    );

    test('401 invalidKey, 429 quota döndürür', () async {
      Future<AiFailureKind?> kindFor(int status, String body) async {
        final service = OpenAiVisionService(
          apiKey: 'sk',
          client: MockClient(
            (_) async => http.Response(
              body,
              status,
              headers: {'content-type': 'application/json; charset=utf-8'},
            ),
          ),
        );
        try {
          await service.analyzeWaste(
            imageBytes: Uint8List(0),
            mimeType: 'image/jpeg',
            languageCode: 'en',
          );
          return null;
        } on AiVisionException catch (e) {
          return e.kind;
        }
      }

      expect(
        await kindFor(
          401,
          '{"error":{"code":"invalid_api_key","message":"Incorrect API key provided"}}',
        ),
        AiFailureKind.invalidKey,
      );
      expect(
        await kindFor(429, '{"error":{"message":"Rate limit reached"}}'),
        AiFailureKind.quota,
      );
    });
  });

  // ---------------------------------------------------------------------------
  // Ayar deposu
  // ---------------------------------------------------------------------------

  group('AiSettingsStore', () {
    test('varsayılan olarak anahtar yoktur ve missingKey fırlatılır', () async {
      final store = AiSettingsStore();
      await store.load();

      expect(AiConfig.geminiApiKey, isEmpty);
      expect(AiConfig.openAiApiKey, isEmpty);
      expect(store.settings.provider, AiProvider.gemini);
      expect(store.settings.hasApiKey, isFalse);
      expect(
        () => store.createService(),
        throwsA(
          isA<AiVisionException>().having(
            (e) => e.kind,
            'kind',
            AiFailureKind.missingKey,
          ),
        ),
      );
    });

    test('Gemini anahtarı kaydedilir, kalıcıdır ve servis üretir', () async {
      final store = AiSettingsStore();
      await store.load();
      await store.save(provider: AiProvider.gemini, apiKey: '  gem-key  ');

      expect(store.settings.provider, AiProvider.gemini);
      expect(store.settings.activeApiKey, 'gem-key');
      final service = store.createService();
      expect(service, isA<GeminiVisionService>());
      expect((service as GeminiVisionService).apiKey, 'gem-key');

      final reloaded = AiSettingsStore();
      await reloaded.load();
      expect(reloaded.settings.provider, AiProvider.gemini);
      expect(reloaded.settings.geminiApiKey, 'gem-key');
      expect(reloaded.settings.hasApiKey, isTrue);
    });

    test('OpenAI sağlayıcısı ve anahtarı ayrı saklanır', () async {
      final store = AiSettingsStore();
      await store.load();
      await store.save(provider: AiProvider.gemini, apiKey: 'gem-key');
      await store.save(provider: AiProvider.openai, apiKey: 'sk-test');

      expect(store.settings.provider, AiProvider.openai);
      expect(store.settings.activeApiKey, 'sk-test');
      expect(store.settings.geminiApiKey, 'gem-key');
      final service = store.createService();
      expect(service, isA<OpenAiVisionService>());
      expect((service as OpenAiVisionService).apiKey, 'sk-test');

      final reloaded = AiSettingsStore();
      await reloaded.load();
      expect(reloaded.settings.provider, AiProvider.openai);
      expect(reloaded.settings.openAiApiKey, 'sk-test');
      expect(reloaded.settings.apiKeyFor(AiProvider.gemini), 'gem-key');
    });

    test('boş anahtar kaydetmek anahtarı temizler', () async {
      final store = AiSettingsStore();
      await store.load();
      await store.save(provider: AiProvider.gemini, apiKey: 'gem-key');
      await store.save(provider: AiProvider.gemini, apiKey: '   ');

      expect(store.settings.hasApiKey, isFalse);
      final reloaded = AiSettingsStore();
      await reloaded.load();
      expect(reloaded.settings.hasApiKey, isFalse);
    });

    test('bilinmeyen kayıtlı sağlayıcı Gemini olarak okunur', () async {
      SharedPreferences.setMockInitialValues({
        AiSettingsStore.providerPref: 'unknown-provider',
        AiSettingsStore.geminiKeyPref: 'stored-gem',
      });
      final store = AiSettingsStore();
      await store.load();

      expect(store.settings.provider, AiProvider.gemini);
      expect(store.settings.geminiApiKey, 'stored-gem');
    });
  });

  // ---------------------------------------------------------------------------
  // Cubit
  // ---------------------------------------------------------------------------

  group('AiCameraCubit', () {
    late AiSettingsStore store;

    setUp(() async {
      store = AiSettingsStore();
      await store.load();
    });

    test(
      'anahtar yokken analiz analyzing → failure(missingKey) olur',
      () async {
        final cubit = AiCameraCubit(settings: store);
        final states = <AiCameraState>[];
        final sub = cubit.stream.listen(states.add);

        await cubit.analyze(Uint8List.fromList([1, 2, 3]));
        await Future<void>.delayed(Duration.zero);

        expect(states.map((s) => s.status).toList(), [
          AiCameraStatus.analyzing,
          AiCameraStatus.failure,
        ]);
        expect(cubit.state.failureKind, AiFailureKind.missingKey);
        expect(cubit.state.imageBytes, isNotNull);

        await sub.cancel();
        await cubit.close();
      },
    );

    test('başarılı analiz, seçim, sınırlama ve yeniden çekme', () async {
      await store.save(provider: AiProvider.gemini, apiKey: 'test-key');
      final fake = _FakeAiService(result: _fixtureAnalysis());
      final cubit = AiCameraCubit(settings: store, serviceFactory: () => fake);
      final bytes = Uint8List.fromList([4, 5, 6]);

      await cubit.analyze(bytes);

      expect(cubit.state.status, AiCameraStatus.success);
      expect(cubit.state.selectedIndex, 0);
      expect(cubit.state.selectedItem?.name, 'Plastic bottle');
      expect(cubit.state.analysis?.items, hasLength(2));
      expect(fake.calls, 1);
      expect(fake.lastBytes, bytes);
      expect(fake.lastMimeType, 'image/jpeg');
      expect(fake.lastLanguageCode, 'en');

      cubit.selectItem(1);
      expect(cubit.state.selectedIndex, 1);
      expect(cubit.state.selectedItem?.name, 'Banana peel');

      cubit.selectItem(99);
      expect(cubit.state.selectedIndex, 1);

      cubit.selectItem(-3);
      expect(cubit.state.selectedIndex, 0);

      cubit.retake();
      expect(cubit.state.status, AiCameraStatus.viewfinder);
      expect(cubit.state.imageBytes, isNull);
      expect(cubit.state.analysis, isNull);

      // Viewfinder'da seçim ve retake etkisizdir.
      cubit.selectItem(1);
      expect(cubit.state.selectedIndex, 0);
      cubit.retake();
      expect(cubit.state.status, AiCameraStatus.viewfinder);

      // Yeniden çekilen fotoğraf tekrar analiz edilir.
      await cubit.analyze(bytes);
      expect(fake.calls, 2);
      expect(cubit.state.status, AiCameraStatus.success);

      await cubit.close();
    });

    test('servis hatası failure durumuna ve türüne yansır', () async {
      await store.save(provider: AiProvider.gemini, apiKey: 'test-key');
      final fake = _FakeAiService(
        error: const AiVisionException(AiFailureKind.quota, 'limit'),
      );
      final cubit = AiCameraCubit(settings: store, serviceFactory: () => fake);
      final bytes = Uint8List.fromList([7, 8]);

      await cubit.analyze(bytes);

      expect(cubit.state.status, AiCameraStatus.failure);
      expect(cubit.state.failureKind, AiFailureKind.quota);
      expect(cubit.state.imageBytes, bytes);
      await cubit.close();
    });

    test('gerçek görsel baytlarının en-boy oranı çözülür', () async {
      await store.save(provider: AiProvider.gemini, apiKey: 'test-key');
      final fake = _FakeAiService(result: _fixtureAnalysis());
      final cubit = AiCameraCubit(settings: store, serviceFactory: () => fake);
      final bytes = _bottleImageBytes();

      await cubit.analyze(bytes);

      expect(cubit.state.status, AiCameraStatus.success);
      expect(cubit.state.imageAspectRatio, greaterThan(0));
      expect(cubit.state.imageAspectRatio, isNot(equals(0.75)));
      await cubit.close();
    });
  });

  // ---------------------------------------------------------------------------
  // Biçimlendirme
  // ---------------------------------------------------------------------------

  group('Formatters.decompositionTime', () {
    test('İngilizce biçimler', () {
      appLanguage.value = AppLanguage.en;
      expect(Formatters.decompositionTime(450), '450 years');
      expect(Formatters.decompositionTime(1), '1 year');
      expect(Formatters.decompositionTime(0.5), '6 months');
      expect(Formatters.decompositionTime(0.1), '1 month');
      expect(Formatters.decompositionTime(1.5), '1.5 years');
      expect(Formatters.decompositionTime(0), '-');
      expect(Formatters.decompositionTime(-2), '-');
    });

    test('Rusça çoğul ekleri', () {
      appLanguage.value = AppLanguage.ru;
      expect(Formatters.decompositionTime(1), '1 год');
      expect(Formatters.decompositionTime(2), '2 года');
      expect(Formatters.decompositionTime(5), '5 лет');
      expect(Formatters.decompositionTime(11), '11 лет');
      expect(Formatters.decompositionTime(21), '21 год');
      expect(Formatters.decompositionTime(0.5), '6 мес.');
    });

    test('Türkmence biçimler', () {
      appLanguage.value = AppLanguage.tk;
      expect(Formatters.decompositionTime(450), '450 ýyl');
      expect(Formatters.decompositionTime(0.5), '6 aý');
      expect(Formatters.decompositionTime(1), '1 ýyl');
    });
  });

  // ---------------------------------------------------------------------------
  // Widget testleri
  // ---------------------------------------------------------------------------

  group('AI Kamera arayüzü', () {
    Future<void> useTallPhone(WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }

    AiCameraState successState({int selectedIndex = 0}) => AiCameraState(
      status: AiCameraStatus.success,
      imageBytes: _bottleImageBytes(),
      imageAspectRatio: 1.0,
      analysis: _fixtureAnalysis(),
      selectedIndex: selectedIndex,
    );

    testWidgets(
      'başarılı sonuç: süre, zarar, özet gösterilir ve nesne seçilebilir',
      (tester) async {
        await useTallPhone(tester);
        var selectedIndex = 0;
        var retook = false;
        final base = successState();

        await tester.pumpWidget(
          MaterialApp(
            theme: buildEcoPointTheme(),
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  return AiResultView(
                    state: AiCameraState(
                      status: base.status,
                      imageBytes: base.imageBytes,
                      imageAspectRatio: base.imageAspectRatio,
                      analysis: base.analysis,
                      selectedIndex: selectedIndex,
                    ),
                    onSelect: (index) => setState(() => selectedIndex = index),
                    onRetake: () => setState(() => retook = true),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pump();

        // İlk nesne seçili: plastik şişe, 450 yıl, 8/10 zarar.
        expect(find.text('Plastic bottle'), findsWidgets);
        expect(find.text('450 years'), findsWidgets);
        expect(find.text('8/10'), findsOneWidget);
        expect(find.text('Time to decompose in nature'), findsOneWidget);
        expect(find.text('Environmental harm'), findsOneWidget);
        expect(find.text('Harm caused'), findsOneWidget);
        expect(
          find.text('Pollutes soil and water for centuries.'),
          findsOneWidget,
        );
        expect(find.text('Put it in the recycling bin.'), findsOneWidget);
        expect(find.text('What to do?'), findsOneWidget);
        expect(find.text('AI Summary'), findsOneWidget);
        expect(find.text('Detected waste (2)'), findsOneWidget);
        expect(find.text('Tap an object to inspect'), findsOneWidget);
        expect(find.text('AI estimate'), findsOneWidget);
        expect(
          find.text('6 months'),
          findsWidgets,
        ); // çipte ikinci nesnenin süresi

        // İkinci nesneye geç: muz kabuğu, 6 ay, 2/10 zarar.
        await tester.tap(find.text('Banana peel').last);
        await tester.pumpAndSettle();

        expect(selectedIndex, 1);
        expect(find.text('2/10'), findsOneWidget);
        expect(
          find.text('Pollutes soil and water for centuries.'),
          findsNothing,
        );
        expect(
          find.text('Decomposes quickly and causes little harm.'),
          findsOneWidget,
        );
        expect(find.text('Use it for compost.'), findsOneWidget);

        // Yeni fotoğraf butonu geri çağrıyı tetikler.
        await tester.tap(find.text('Take a New Photo'));
        await tester.pumpAndSettle();
        expect(retook, isTrue);
      },
    );

    testWidgets('nesne bulunamayan sonuç mesajı ve özeti gösterir', (
      tester,
    ) async {
      await useTallPhone(tester);
      var retook = false;
      final state = AiCameraState(
        status: AiCameraStatus.success,
        imageBytes: _bottleImageBytes(),
        imageAspectRatio: 1.0,
        analysis: const WasteAnalysis(
          summary: 'No recognizable waste was found in this photo.',
          items: [],
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildEcoPointTheme(),
          home: Scaffold(
            body: AiResultView(
              state: state,
              onSelect: (_) {},
              onRetake: () => retook = true,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(
        find.text(
          'No recognizable waste was found in this photo. Try again with a closer, sharper photo.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('No recognizable waste was found in this photo.'),
        findsOneWidget,
      );
      expect(find.text('AI Summary'), findsOneWidget);
      expect(find.text('Tap an object to inspect'), findsNothing);

      await tester.tap(find.text('Take a New Photo'));
      await tester.pumpAndSettle();
      expect(retook, isTrue);
    });

    testWidgets('geçersiz anahtar hatası ilgili butonları gösterir', (
      tester,
    ) async {
      await useTallPhone(tester);
      var retried = false;
      var retook = false;
      var openedSettings = false;
      final state = AiCameraState(
        status: AiCameraStatus.failure,
        imageBytes: _bottleImageBytes(),
        imageAspectRatio: 1.0,
        failureKind: AiFailureKind.invalidKey,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildEcoPointTheme(),
          home: Scaffold(
            body: AiResultView(
              state: state,
              onSelect: (_) {},
              onRetake: () => retook = true,
              onRetry: () => retried = true,
              onOpenSettings: () => openedSettings = true,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Analysis could not be completed'), findsOneWidget);
      expect(
        find.text('The API key seems to be invalid. Check it in settings.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Add API Key'));
      await tester.pump();
      expect(openedSettings, isTrue);

      await tester.tap(find.text('Try Again'));
      await tester.pump();
      expect(retried, isTrue);

      await tester.tap(find.text('Take a New Photo'));
      await tester.pump();
      expect(retook, isTrue);
    });

    testWidgets('ağ hatasında Tekrar Dene ve Yeni Fotoğraf Çek gösterilir', (
      tester,
    ) async {
      await useTallPhone(tester);
      var retried = false;
      final state = AiCameraState(
        status: AiCameraStatus.failure,
        imageBytes: _bottleImageBytes(),
        imageAspectRatio: 1.0,
        failureKind: AiFailureKind.network,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildEcoPointTheme(),
          home: Scaffold(
            body: AiResultView(
              state: state,
              onSelect: (_) {},
              onRetake: () {},
              onRetry: () => retried = true,
              onOpenSettings: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      expect(
        find.text(
          'Could not connect to the internet. Check your connection and try again.',
        ),
        findsOneWidget,
      );
      expect(find.text('Add API Key'), findsNothing);

      await tester.tap(find.text('Try Again'));
      await tester.pump();
      expect(retried, isTrue);
    });

    testWidgets('analiz sürerken yükleniyor mesajı görünür', (tester) async {
      await useTallPhone(tester);
      final state = AiCameraState(
        status: AiCameraStatus.analyzing,
        imageBytes: _bottleImageBytes(),
        imageAspectRatio: 1.0,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildEcoPointTheme(),
          home: Scaffold(body: AiAnalyzingView(state: state)),
        ),
      );
      await tester.pump();

      expect(find.text('AI is analyzing the photo...'), findsOneWidget);
      expect(
        find.text(
          'Objects are being recognized and their environmental impact estimated.',
        ),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets(
      'ayar sayfası boş anahtarı reddeder, kaydeder ve sağlayıcı değiştirir',
      (tester) async {
        final store = AiSettingsStore();
        await store.load();
        bool? result;

        await tester.pumpWidget(
          MaterialApp(
            theme: buildEcoPointTheme(),
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      result = await showAiSettingsSheet(context, store: store);
                    },
                    child: const Text('open-sheet'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('open-sheet'));
        await tester.pumpAndSettle();

        expect(find.text('AI Settings'), findsOneWidget);
        expect(find.text('Provider'), findsOneWidget);
        expect(find.text('Gemini'), findsOneWidget);
        expect(find.text('OpenAI'), findsOneWidget);
        expect(find.text('API Key'), findsOneWidget);
        expect(
          find.text('The key is stored only on this device.'),
          findsOneWidget,
        );

        // Boş anahtar kaydedilemez.
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(find.text('API key cannot be empty.'), findsOneWidget);
        expect(store.settings.hasApiKey, isFalse);

        // Gemini anahtarı kaydedilir.
        await tester.enterText(find.byType(TextField), 'gem-key-123');
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(result, isTrue);
        expect(find.text('AI Settings'), findsNothing);
        expect(store.settings.provider, AiProvider.gemini);
        expect(store.settings.geminiApiKey, 'gem-key-123');

        // Tekrar aç, OpenAI'a geç ve kaydet.
        result = null;
        await tester.tap(find.text('open-sheet'));
        await tester.pumpAndSettle();
        expect(find.text('AI Settings'), findsOneWidget);

        await tester.tap(find.text('OpenAI'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'sk-test-456');
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        expect(result, isTrue);
        expect(store.settings.provider, AiProvider.openai);
        expect(store.settings.openAiApiKey, 'sk-test-456');
        expect(store.settings.geminiApiKey, 'gem-key-123');
      },
    );
  });
}
