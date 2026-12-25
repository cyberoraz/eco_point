import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/ai/ai_settings_store.dart';
import '../../core/ai/ai_vision_service.dart';
import '../../core/ai/waste_analysis.dart';
import '../../core/l10n/app_strings.dart';

/// AI Kamera ekranının bulunduğu aşama.
enum AiCameraStatus {
  /// Canlı kamera görüntüsü; fotoğraf bekleniyor.
  viewfinder,

  /// Fotoğraf AI'ya gönderildi, yanıt bekleniyor.
  analyzing,

  /// Analiz tamamlandı (nesne bulunmuş veya bulunamamış olabilir).
  success,

  /// API/ağ/yanıt hatası oluştu.
  failure,
}

/// AI Kamera ekranının durumu.
class AiCameraState {
  const AiCameraState({
    this.status = AiCameraStatus.viewfinder,
    this.imageBytes,
    this.imageAspectRatio = 0.75,
    this.analysis,
    this.selectedIndex = 0,
    this.failureKind,
    this.errorDetails,
  });

  final AiCameraStatus status;

  /// Çekilen (veya analiz edilen) fotoğrafın JPEG baytları.
  final Uint8List? imageBytes;

  /// Fotoğrafın genişlik / yükseklik oranı (kutu hizalaması için).
  final double imageAspectRatio;

  final WasteAnalysis? analysis;

  /// Seçili nesnenin [WasteAnalysis.items] içindeki sırası.
  final int selectedIndex;

  final AiFailureKind? failureKind;
  final String? errorDetails;

  bool get isBusy => status == AiCameraStatus.analyzing;

  /// Şu an seçili olan atık nesnesi (yoksa null).
  WasteItem? get selectedItem {
    final items = analysis?.items;
    if (items == null || items.isEmpty) return null;
    return items[selectedIndex.clamp(0, items.length - 1)];
  }
}

/// AI Kamera akışını yönetir: fotoğrafı analiz ettirir, seçili nesneyi
/// değiştirir ve yeniden fotoğraf çekmeye döner.
class AiCameraCubit extends Cubit<AiCameraState> {
  AiCameraCubit({required this.settings, this.serviceFactory})
    : super(const AiCameraState());

  final AiSettingsStore settings;
  final AiVisionService Function()? serviceFactory;

  /// Fotoğrafı seçili sağlayıcıya gönderir ve sonucu yayınlar.
  Future<void> analyze(Uint8List imageBytes) async {
    if (state.isBusy) return;

    final aspect = await _decodeAspectRatio(imageBytes) ?? 0.75;
    if (isClosed) return;

    emit(
      AiCameraState(
        status: AiCameraStatus.analyzing,
        imageBytes: imageBytes,
        imageAspectRatio: aspect,
      ),
    );

    try {
      final AiVisionService service;
      try {
        service = serviceFactory?.call() ?? settings.createService();
      } on AiVisionException catch (e) {
        _emitFailure(imageBytes, aspect, e.kind, e.details);
        return;
      }

      final analysis = await service.analyzeWaste(
        imageBytes: imageBytes,
        mimeType: 'image/jpeg',
        languageCode: appLanguage.value.name,
      );
      if (isClosed) return;

      emit(
        AiCameraState(
          status: AiCameraStatus.success,
          imageBytes: imageBytes,
          imageAspectRatio: aspect,
          analysis: analysis,
          selectedIndex: 0,
        ),
      );
    } on AiVisionException catch (e) {
      _emitFailure(imageBytes, aspect, e.kind, e.details);
    } catch (e) {
      _emitFailure(imageBytes, aspect, AiFailureKind.unknown, e.toString());
    }
  }

  /// Sonuç ekranında bir nesneyi seçer (fotoğraf etiketi veya alt liste).
  void selectItem(int index) {
    final items = state.analysis?.items;
    if (state.status != AiCameraStatus.success ||
        items == null ||
        items.isEmpty) {
      return;
    }
    final safeIndex = index.clamp(0, items.length - 1);
    if (safeIndex == state.selectedIndex) return;

    emit(
      AiCameraState(
        status: state.status,
        imageBytes: state.imageBytes,
        imageAspectRatio: state.imageAspectRatio,
        analysis: state.analysis,
        selectedIndex: safeIndex,
      ),
    );
  }

  /// Sonuç veya hata ekranından canlı kamera görünümüne döner.
  void retake() {
    if (state.status == AiCameraStatus.viewfinder) return;
    emit(const AiCameraState());
  }

  void _emitFailure(
    Uint8List imageBytes,
    double aspect,
    AiFailureKind kind,
    String? details,
  ) {
    if (isClosed) return;
    emit(
      AiCameraState(
        status: AiCameraStatus.failure,
        imageBytes: imageBytes,
        imageAspectRatio: aspect,
        failureKind: kind,
        errorDetails: details,
      ),
    );
  }

  /// Fotoğrafın gerçek en-boy oranını çözer; başarısız olursa null.
  Future<double?> _decodeAspectRatio(Uint8List bytes) async {
    ui.Codec? codec;
    try {
      codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final image = frame.image;
      final ratio = image.width / image.height;
      image.dispose();
      return ratio.isFinite && ratio > 0 ? ratio : null;
    } catch (_) {
      return null;
    } finally {
      codec?.dispose();
    }
  }
}
