import 'package:flutter/foundation.dart' show debugPrint;

import '../../core/constants/app_constants.dart';
import '../../core/di.dart';
import '../../core/services/points_rule.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/collection_receipt.dart';
import '../../data/models/point_transaction.dart';
import '../../data/repositories/achievement_service.dart';
import '../../data/repositories/notifications_repository.dart';
import '../../data/repositories/points_repository.dart';
import '../../data/repositories/receipts_repository.dart';
import '../../core/qr/qr_payload.dart';

class ImportReceiptUseCase {
  Future<ImportReceiptOutcome> execute({
    required CollectionReceiptQrPayload payload,
    required String studentId,
  }) async {
    final bool isMulti = payload.isMultiItem;
    if (!isMulti && payload.studentId != studentId) {
      return const ImportReceiptOutcome.failure('wrong_student');
    }

    // Makbuzun kendi içindeki puan, ağırlık ve oran tutarlı olmalı.
    // Oran taşımayan eski QR'lar varsayılan oranlarla doğrulanır.
    if (isMulti) {
      var computedPoints = 0;
      for (final line in payload.items!) {
        final rate = AppConstants.defaultRatesPerKg[line.materialType.id] ?? 0;
        final expected = PointsRule.calculate(
          weightGrams: line.weightGrams,
          pointsPerKg: rate,
        );
        if (line.weightGrams <= 0 ||
            line.points <= 0 ||
            expected <= 0 ||
            line.points != expected) {
          return const ImportReceiptOutcome.failure('invalid_receipt');
        }
        computedPoints += line.points;
      }
      if (payload.weightGrams <= 0 ||
          payload.points <= 0 ||
          computedPoints != payload.points) {
        return const ImportReceiptOutcome.failure('invalid_receipt');
      }
    } else {
      final rate =
          payload.pointsPerKg ??
          AppConstants.defaultRatesPerKg[payload.materialType.id] ??
          0;
      final expectedPoints = PointsRule.calculate(
        weightGrams: payload.weightGrams,
        pointsPerKg: rate,
      );
      if (payload.weightGrams <= 0 ||
          payload.points <= 0 ||
          expectedPoints <= 0 ||
          payload.points != expectedPoints) {
        return const ImportReceiptOutcome.failure('invalid_receipt');
      }
    }

    final receiptsRepo = sl<ReceiptsRepository>();
    final pointsRepo = sl<PointsRepository>();

    if (receiptsRepo.contains(payload.transactionId)) {
      return const ImportReceiptOutcome.failure('duplicate');
    }

    // 1) Teslimat kaydı. Aynı işlem eşzamanlı iki kez gelirse ikincisi
    //    eklenmez ve duplicate olarak reddedilir.
    final now = DateTime.now();
    final receipt = CollectionReceipt(
      transactionId: payload.transactionId,
      studentId: isMulti ? studentId : payload.studentId,
      materialType: payload.materialType,
      weightGrams: payload.weightGrams,
      points: payload.points,
      collectorId: '',
      collectionPoint: '',
      createdAt: payload.createdAt.toLocal(),
      importedAt: now,
      items: payload.items
          ?.map(
            (line) => CollectionReceiptItem(
              materialType: line.materialType,
              weightGrams: line.weightGrams,
              points: line.points,
            ),
          )
          .toList(growable: false),
    );
    try {
      if (!await receiptsRepo.putIfAbsent(receipt)) {
        return const ImportReceiptOutcome.failure('duplicate');
      }
    } catch (e, st) {
      debugPrint('Teslimat kaydı yazılamadı: $e\n$st');
      return const ImportReceiptOutcome.failure('failed');
    }

    // 2) Puan hareketi. Yazılamazsa makbuz kaydını geri al ki kullanıcı
    //    aynı QR'ı tekrar deneyebilsin.
    try {
      final itemCount = payload.items?.length ?? 1;
      await pointsRepo.add(
        type: PointTxType.earn,
        points: payload.points,
        sourceTransactionId: payload.transactionId,
        description: isMulti
            ? 'Otomat teslimatı · $itemCount kalem · ${Formatters.weight(payload.weightGrams)}'
            : '${payload.materialType.canonicalLabel} teslim edildi · ${Formatters.weight(payload.weightGrams)}',
      );
    } catch (e, st) {
      debugPrint('Makbuz puanı yazılamadı: $e\n$st');
      await receiptsRepo.remove(payload.transactionId);
      return const ImportReceiptOutcome.failure('failed');
    }

    // 3) Bildirim — puan zaten eklendi; bildirim hatası içe aktarmayı bozmaz.
    try {
      final itemCount = payload.items?.length ?? 1;
      await sl<NotificationsRepository>().add(
        title: isMulti ? 'Otomat teslimatı' : 'Teslimat onaylandı',
        message: isMulti
            ? 'Otomat teslimatı · $itemCount kalem · +${Formatters.point(payload.points)} puan'
            : '${payload.materialType.canonicalLabel} · ${Formatters.weight(payload.weightGrams)} · +${Formatters.point(payload.points)} puan',
      );
    } catch (e, st) {
      debugPrint('Teslimat bildirimi eklenemedi: $e\n$st');
    }

    // 4) Rozet kontrolü — başarısızlığı puanı geri almaz.
    var summaries = const <AchievementSummary>[];
    try {
      final unlocked = await sl<AchievementService>().evaluateAndUnlock();
      summaries = AchievementSummary.listFrom(unlocked);
    } catch (e, st) {
      debugPrint('Rozet değerlendirmesi başarısız: $e\n$st');
    }

    return ImportReceiptOutcome.success(receipt, summaries);
  }
}

/// Ekranlara aktarılan sonuç.
class ImportReceiptOutcome {
  const ImportReceiptOutcome.success(this.receipt, this.newAchievements)
    : success = true,
      failureReason = null;

  const ImportReceiptOutcome.failure(this.failureReason)
    : success = false,
      receipt = null,
      newAchievements = const [];

  final bool success;
  final String? failureReason;
  final CollectionReceipt? receipt;
  final List<AchievementSummary> newAchievements;
}

/// Rozet ekran özeti (rozet başlığı ekranda gösterilir).
class AchievementSummary {
  const AchievementSummary({required this.title});

  final String title;

  static List<AchievementSummary> listFrom(List<dynamic> achievements) =>
      achievements
          .map((a) => AchievementSummary(title: a.title as String))
          .toList(growable: false);
}
