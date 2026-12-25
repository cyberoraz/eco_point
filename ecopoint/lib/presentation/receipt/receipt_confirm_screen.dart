import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/di.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/qr/qr_payload.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../data/repositories/profile_repository.dart';
import '../../domain/usecases/import_receipt_usecase.dart';
import '../common/widgets.dart';

class ReceiptConfirmData {
  ReceiptConfirmData({required this.payload, required this.alreadyProcessed});

  final CollectionReceiptQrPayload payload;
  final bool alreadyProcessed;
}

/// Teslimat onay ekranı — QR okutulduktan sonra özet gösterilir.
class ReceiptConfirmScreen extends StatefulWidget {
  const ReceiptConfirmScreen({super.key, required this.data});

  final ReceiptConfirmData data;

  @override
  State<ReceiptConfirmScreen> createState() => _ReceiptConfirmScreenState();
}

class _ReceiptConfirmScreenState extends State<ReceiptConfirmScreen> {
  bool _processing = false;

  @override
  Widget build(BuildContext context) {
    final payload = widget.data.payload;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Atık Teslimini Onayla'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppTokens.spaceLg,
            AppTokens.spaceSm,
            AppTokens.spaceLg,
            28,
          ),
          children: [
            // Özet başlık — kart içine alınmadan doğrudan içerik.
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppTokens.spaceMd),
              child: Column(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                  Text(
                    tr('Teslimat Doğrulandı!'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppTokens.spaceLg),
                  Container(
                    width: 76,
                    height: 76,
                    padding: const EdgeInsets.all(AppTokens.spaceMd),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Image.asset(
                      payload.materialType.emojiAsset,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.recycling_rounded,
                        color: AppColors.primaryDark,
                        size: 36,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                  Text(
                    payload.isMultiItem
                        ? tr('Otomat Teslimatı')
                        : payload.materialType.label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceXs),
                  Text(
                    Formatters.weight(payload.weightGrams),
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 30,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.spaceMd,
                      vertical: AppTokens.spaceSm,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.warningContainer,
                      borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: AppColors.warning,
                          size: 20,
                        ),
                        const SizedBox(width: AppTokens.spaceXs),
                        Text(
                          '${Formatters.point(payload.points)} puan',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 17,
                            color: AppColors.onWarningContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTokens.spaceSm),

            if (payload.isMultiItem) ...[
              EcoCard(
                child: Column(
                  children: [
                    for (final line in payload.items!) ...[
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceMuted,
                              borderRadius: BorderRadius.circular(
                                AppTokens.radiusSm,
                              ),
                            ),
                            child: Image.asset(
                              line.materialType.emojiAsset,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.recycling_rounded,
                                color: AppColors.primaryDark,
                                size: 20,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppTokens.spaceMd),
                          Expanded(
                            child: Text(
                              line.materialType.label,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                          Text(
                            Formatters.weight(line.weightGrams),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(width: AppTokens.spaceSm),
                          Text(
                            '+${Formatters.point(line.points)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ],
                      ),
                      if (line != payload.items!.last)
                        const Divider(height: AppTokens.spaceLg),
                    ],
                    const Divider(height: AppTokens.spaceXl),
                    _row(
                      tr('Toplam ağırlık'),
                      Formatters.weight(payload.weightGrams),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
            ],

            EcoCard(
              child: Column(
                children: [
                  if (!payload.isMultiItem) ...[
                    _row(tr('Ağırlık'), Formatters.weight(payload.weightGrams)),
                    const Divider(height: AppTokens.spaceLg),
                  ],
                  _row(
                    tr('Teslim Tarihi'),
                    Formatters.dateTime(payload.createdAt.toLocal()),
                  ),
                  const Divider(height: AppTokens.spaceLg),
                  _row(
                    tr('İşlem Numarası'),
                    payload.transactionId,
                    small: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTokens.spaceLg),

            if (widget.data.alreadyProcessed) ...[
              Container(
                padding: const EdgeInsets.all(AppTokens.spaceMd),
                decoration: BoxDecoration(
                  color: AppColors.warningContainer,
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.warning_rounded,
                      color: AppColors.warning,
                      size: 22,
                    ),
                    const SizedBox(width: AppTokens.spaceSm),
                    Expanded(
                      child: Text(
                        tr(
                          'Bu işlem daha önce hesabına eklendi. Puan ikinci kez eklenmez.',
                        ),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          height: 1.35,
                          color: AppColors.onWarningContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => context.pop(),
                  child: Text(tr('Geri')),
                ),
              ),
            ] else ...[
              SizedBox(
                width: double.infinity,
                height: AppTokens.controlHeight,
                child: FilledButton.icon(
                  onPressed: _processing ? null : _confirm,
                  icon: _processing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_circle_rounded),
                  label: Text(tr('Puanları Hesabıma Ekle')),
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm),
              TextButton(
                onPressed: _processing ? null : () => context.pop(),
                child: Text(tr('Vazgeç')),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _confirm() async {
    if (_processing) {
      return;
    }
    setState(() => _processing = true);
    try {
      final profile = await sl<ProfileRepository>().getActive();
      if (!mounted) {
        return;
      }
      if (profile == null) {
        showPointsSnack(
          context,
          message: tr('Önce profilini oluştur.'),
          success: false,
        );
        return;
      }
      ImportReceiptOutcome outcome;
      try {
        outcome = await sl<ImportReceiptUseCase>().execute(
          payload: widget.data.payload,
          studentId: profile.id,
        );
      } catch (_) {
        outcome = ImportReceiptOutcome.failure('failed');
      }
      if (!mounted) {
        return;
      }
      if (outcome.success) {
        context.pushReplacement('/receipt-success', extra: outcome);
      } else {
        final message = switch (outcome.failureReason) {
          'duplicate' => tr(
            'Bu işlem daha önce puanlandı. Puanlar tekrar eklenmez.',
          ),
          'wrong_student' => tr(
            'Bu teslimat sana ait değil; hesabına eklenmedi.',
          ),
          'invalid_receipt' => tr(
            'Bu QR makbuzu geçersiz veya tutarsız; puanlar eklenmedi.',
          ),
          'failed' => tr(
            'Kayıt sırasında bir sorun oluştu. Lütfen tekrar dene.',
          ),
          _ => tr('Teslimat onaylanamadı. Tekrar dene.'),
        };
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            icon: const Icon(
              Icons.info_rounded,
              color: AppColors.warning,
              size: 36,
            ),
            title: Text(tr('İşlem Tamamlanmadı')),
            content: Text(message),
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(tr('Tamam')),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _processing = false);
      }
    }
  }

  Widget _row(String label, String value, {bool small = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
        const SizedBox(width: AppTokens.spaceMd),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: small ? 12 : 14.5,
              color: AppColors.textDark,
            ),
          ),
        ),
      ],
    );
  }
}
