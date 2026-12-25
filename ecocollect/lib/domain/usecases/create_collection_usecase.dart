import 'package:flutter/foundation.dart';

import '../../core/constants/app_constants.dart';
import '../../core/di.dart';
import '../../core/qr/material_type.dart';
import '../../core/qr/qr_payload.dart';
import '../../core/services/points_rule.dart';
import '../../core/utils/formatters.dart';
import '../../data/repositories/collection_repository.dart';
import '../../data/repositories/rates_repository.dart';

/// Görevli tarafındaki teslimat oluşturma kuralları:
/// 1) material listeden geçerli ve aktif mi
/// 2) ağırlık sınırlar içinde mi (min/max)
/// 3) puan hesabı ortak [PointsRule] ile
/// 4) ÖNCE kayıt Hive'a yazılır, SONRASINDA receipt QR payload döner
///    ("İşlem kaydı oluşturulmadan QR sonucu gösterilmesin").
class CreateCollectionUseCase {
  /// [weightKgText] ekrandan gelen ham metin (virgül veya nokta ondalık).
  Future<CreateCollectionOutcome> execute({
    required StudentQrPayload student,
    required MaterialType materialType,
    required String weightKgText,
    required String collectorId,
  }) async {
    final rates = sl<RatesRepository>();
    final records = sl<CollectionRepository>();

    if (!rates.isActiveOf(materialType)) {
      return const CreateCollectionOutcome.failure('material_inactive');
    }

    final weightGrams = parseKgToGrams(weightKgText);
    if (weightGrams == null) {
      return const CreateCollectionOutcome.failure('invalid_weight');
    }
    if (weightGrams < AppConstants.minWeightGrams) {
      return const CreateCollectionOutcome.failure('weight_too_low');
    }
    if (weightGrams > AppConstants.maxWeightGrams) {
      return const CreateCollectionOutcome.failure('weight_too_high');
    }

    double rate;
    int points;
    try {
      rate = rates.pointsPerKgOf(materialType);
      if (!rate.isFinite || rate <= 0) {
        return const CreateCollectionOutcome.failure('invalid_rate');
      }
      points = PointsRule.calculate(
        weightGrams: weightGrams,
        pointsPerKg: rate,
      );
      if (points <= 0) {
        return const CreateCollectionOutcome.failure('invalid_rate');
      }
    } on Object {
      return const CreateCollectionOutcome.failure('invalid_rate');
    }

    final transactionId = records.newTransactionId();
    final now = DateTime.now();

    // 1) KAYIT önce yazılır.
    try {
      await records.add(
        transactionId: transactionId,
        studentId: student.studentId,
        studentName: student.name,
        className: student.className,
        materialType: materialType,
        weightGrams: weightGrams,
        points: points,
        collectorId: collectorId,
        createdAt: now,
      );
    } on Object {
      return const CreateCollectionOutcome.failure('save_failed');
    }

    // 2) Kayıt yazıldıktan sonra QR içeriği döner.
    final payload = CollectionReceiptQrPayload(
      version: 1,
      transactionId: transactionId,
      studentId: student.studentId,
      materialType: materialType,
      weightGrams: weightGrams,
      points: points,
      createdAt: now,
      pointsPerKg: rate,
    );

    return CreateCollectionOutcome.success(
      payload: payload,
      weightGrams: weightGrams,
      points: points,
    );
  }

  /// "2,6" veya "2.6" → 2600; bozuk girdi → null.
  static int? parseKgToGrams(String text) {
    final normalized = text.trim().replaceAll(',', '.');
    if (normalized.isEmpty) {
      return null;
    }
    final value = double.tryParse(normalized);
    if (value == null || !value.isFinite || value.isNegative) {
      return null;
    }
    final grams = (value * 1000).round();
    if (grams <= 0) {
      return null;
    }
    return grams;
  }

  /// Önizleme: ekrandaki canlı puan tahmini (kayıt yazmaz).
  int? previewPoints({
    required MaterialType materialType,
    required String weightKgText,
  }) {
    try {
      final grams = parseKgToGrams(weightKgText);
      if (grams == null) {
        return null;
      }
      final rate = sl<RatesRepository>().pointsPerKgOf(materialType);
      return PointsRule.calculate(weightGrams: grams, pointsPerKg: rate);
    } on Object {
      return null;
    }
  }

  /// Ağır biçimli ağırlık metni: 2600 → "2,6 kg"
  static String formatWeight(int grams) => Formatters.weight(grams);
}

@immutable
class CreateCollectionOutcome {
  const CreateCollectionOutcome.success({
    required this.payload,
    required this.weightGrams,
    required this.points,
  }) : success = true,
       failureReason = null;

  const CreateCollectionOutcome.failure(this.failureReason)
    : success = false,
      payload = null,
      weightGrams = null,
      points = null;

  final bool success;
  final String? failureReason;
  final CollectionReceiptQrPayload? payload;
  final int? weightGrams;
  final int? points;
}
