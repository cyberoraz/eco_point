import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/data/data_change_bus.dart';
import '../../core/di.dart';
import '../../core/qr/material_type.dart';
import '../../core/qr/qr_payload.dart';
import '../../core/services/points_rule.dart';
import '../../data/repositories/collector_profile_repository.dart';
import '../../data/repositories/rates_repository.dart';
import '../../domain/usecases/create_collection_usecase.dart';

/// Tartım ekranı durumu: malzeme seçimi, ağırlık girişi, canlı puan
/// önizlemesi ve onay sonrası makbuz sonucu.
class WeighingCubit extends Cubit<WeighingState> {
  WeighingCubit() : super(const WeighingState()) {
    _ratesSub = sl<DataChangeBus>().stream.listen((type) {
      if (type == DataChangeType.rates && !isClosed) {
        emit(
          state.copyWith(
            activeMaterials:
                sl<RatesRepository>().activeMaterials().toList(),
          ),
        );
      }
    });
  }

  late final StreamSubscription<DataChangeType> _ratesSub;

  @override
  Future<void> close() async {
    await _ratesSub.cancel();
    return super.close();
  }

  /// Öğrenci doğrulandı; ekran temiz durumda açılır.
  Future<void> initForStudent(StudentQrPayload student) async {
    final profile = await sl<CollectorProfileRepository>().getActive();
    if (isClosed) {
      return;
    }
    emit(
      WeighingState(
        student: student,
        collectorId: profile?.id ?? '',
        activeMaterials:
            sl<RatesRepository>().activeMaterials().toList(growable: false),
      ),
    );
  }

  void selectMaterial(MaterialType type) {
    if (state.status != WeighingStatus.editing || state.isSaving) {
      return;
    }
    emit(state.copyWith(selectedMaterial: type, failureReason: null));
    _recomputePreview();
  }

  void setWeightText(String text) {
    if (state.status != WeighingStatus.editing || state.isSaving) {
      return;
    }
    emit(state.copyWith(weightKgText: text, failureReason: null));
    _recomputePreview();
  }

  void _recomputePreview() {
    final material = state.selectedMaterial;
    if (material == null || state.weightKgText.isEmpty) {
      emit(state.copyWith(clearPreview: true, failureReason: null));
      return;
    }
    final grams = CreateCollectionUseCase.parseKgToGrams(state.weightKgText);
    if (grams == null) {
      emit(state.copyWith(clearPreview: true));
      return;
    }
    try {
      final rate = sl<RatesRepository>().pointsPerKgOf(material);
      emit(
        state.copyWith(
          previewPoints:
              PointsRule.calculate(weightGrams: grams, pointsPerKg: rate),
          failureReason: null,
        ),
      );
    } on Object {
      emit(state.copyWith(clearPreview: true));
    }
  }

  Future<void> submit() async {
    // Çift dokunma / tekrar gönderim: aynı anda iki kayıt oluşmasın.
    if (state.isSaving || state.status != WeighingStatus.editing) {
      return;
    }
    final student = state.student;
    final material = state.selectedMaterial;
    if (material == null) {
      emit(state.copyWith(failureReason: 'select_material'));
      return;
    }
    if (student == null) {
      emit(state.copyWith(failureReason: 'student_missing'));
      return;
    }
    final collectorId = state.collectorId ?? '';
    final weightText = state.weightKgText;
    emit(state.copyWith(isSaving: true, failureReason: null));

    CreateCollectionOutcome outcome;
    try {
      outcome = await sl<CreateCollectionUseCase>().execute(
        student: student,
        materialType: material,
        weightKgText: weightText,
        collectorId: collectorId,
      );
    } on Object {
      outcome = const CreateCollectionOutcome.failure('save_failed');
    }
    if (isClosed) {
      return;
    }
    if (!outcome.success) {
      emit(
        state.copyWith(
          isSaving: false,
          failureReason: outcome.failureReason ?? 'save_failed',
        ),
      );
      return;
    }
    final receipt = outcome.payload;
    if (receipt == null) {
      emit(state.copyWith(isSaving: false, failureReason: 'save_failed'));
      return;
    }
    sl<DataChangeBus>().notify(DataChangeType.collections);
    emit(
      WeighingState(
        student: student,
        collectorId: collectorId,
        activeMaterials: state.activeMaterials,
        status: WeighingStatus.done,
        receipt: receipt,
      ),
    );
  }

  /// "Yeni Teslimat" — makbuz ekranı sıfırlanır, aynı öğrenci ile devam.
  Future<void> resetForNewDelivery() async {
    final student = state.student;
    if (student != null) {
      await initForStudent(student);
    }
  }
}

enum WeighingStatus { editing, done }

class WeighingState {
  const WeighingState({
    this.student,
    this.collectorId,
    this.activeMaterials = const [],
    this.selectedMaterial,
    this.weightKgText = '',
    this.previewPoints,
    this.status = WeighingStatus.editing,
    this.receipt,
    this.failureReason,
    this.isSaving = false,
  });

  final StudentQrPayload? student;
  final String? collectorId;
  final List<MaterialType> activeMaterials;
  final MaterialType? selectedMaterial;
  final String weightKgText;
  final int? previewPoints;
  final WeighingStatus status;
  final CollectionReceiptQrPayload? receipt;
  final String? failureReason;
  final bool isSaving;

  WeighingState copyWith({
    StudentQrPayload? student,
    String? collectorId,
    List<MaterialType>? activeMaterials,
    MaterialType? selectedMaterial,
    String? weightKgText,
    int? previewPoints,
    bool clearPreview = false,
    WeighingStatus? status,
    CollectionReceiptQrPayload? receipt,
    String? failureReason,
    bool? isSaving,
  }) => WeighingState(
    student: student ?? this.student,
    collectorId: collectorId ?? this.collectorId,
    activeMaterials: activeMaterials ?? this.activeMaterials,
    selectedMaterial: selectedMaterial ?? this.selectedMaterial,
    weightKgText: weightKgText ?? this.weightKgText,
    previewPoints:
        clearPreview ? null : (previewPoints ?? this.previewPoints),
    status: status ?? this.status,
    receipt: receipt ?? this.receipt,
    failureReason: failureReason,
    isSaving: isSaving ?? this.isSaving,
  );
}
