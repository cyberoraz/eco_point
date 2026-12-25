import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../domain/usecases/import_receipt_usecase.dart';
import '../common/widgets.dart';

/// Teslimat başarı ekranı — kısa animasyon + rozet bildirimleri.
class ReceiptSuccessScreen extends StatefulWidget {
  const ReceiptSuccessScreen({super.key, required this.outcome});

  final ImportReceiptOutcome outcome;

  @override
  State<ReceiptSuccessScreen> createState() => _ReceiptSuccessScreenState();
}

class _ReceiptSuccessScreenState extends State<ReceiptSuccessScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  late final Animation<double> _pop;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _scale = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack);
    _pop = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _ctrl, curve: const Interval(0.35, 1)));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final receipt = widget.outcome.receipt!;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTokens.spaceXl),
            child: Column(
              children: [
                ScaleTransition(
                  scale: _scale,
                  child: Container(
                    padding: const EdgeInsets.all(AppTokens.spaceLg),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 50,
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.spaceLg),
                Text(
                  tr('Teslimat Başarılı!'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceXs),
                Text(
                  tr('Puanların hesabına eklendi'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceXl),
                SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.12),
                    end: Offset.zero,
                  ).animate(_pop),
                  child: FadeTransition(
                    opacity: _pop,
                    child: EcoCard(
                      padding: const EdgeInsets.all(AppTokens.spaceLg),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                tr('Kazanılan Puan'),
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '+${Formatters.point(receipt.points)}',
                                style: const TextStyle(
                                  color: AppColors.primaryDark,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 20,
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: AppTokens.spaceXl),
                          if (receipt.isMultiItem) ...[
                            _row(
                              tr('Otomat Teslimatı'),
                              tr('{adet} kalem', {
                                'adet': '${receipt.items!.length}',
                              }),
                            ),
                            for (final item in receipt.items!)
                              _row(
                                '   ${item.materialType.label}',
                                '+${Formatters.point(item.points)} · ${Formatters.weight(item.weightGrams)}',
                              ),
                          ] else
                            _row(tr('Atık Türü'), receipt.materialType.label),
                          _row(
                            tr('Ağırlık'),
                            Formatters.weight(receipt.weightGrams),
                          ),
                          _row(
                            tr('Teslim Tarihi'),
                            Formatters.dateTime(receipt.createdAt.toLocal()),
                          ),
                          _row(
                            tr('İşlem Numarası'),
                            receipt.transactionId,
                            small: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (widget.outcome.newAchievements.isNotEmpty)
                  const SizedBox(height: AppTokens.spaceMd),
                ...widget.outcome.newAchievements.map(_badge),
                const SizedBox(height: AppTokens.spaceXl),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => context.go('/home'),
                    child: Text(tr('Ana Sayfaya Dön')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value, {bool small = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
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
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: small ? 12 : 14.5,
                color: AppColors.textDark,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(AchievementSummary a) {
    return FadeTransition(
      opacity: _pop,
      child: Container(
        margin: const EdgeInsets.only(top: AppTokens.spaceSm),
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.spaceMd,
          vertical: AppTokens.spaceSm,
        ),
        decoration: BoxDecoration(
          color: AppColors.warningContainer,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          border: Border.all(color: AppColors.warning.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.emoji_events_rounded,
              color: AppColors.onWarningContainer,
              size: 20,
            ),
            const SizedBox(width: AppTokens.spaceSm),
            Flexible(
              child: Text(
                localizeStoredText('Yeni rozet: ${a.title}'),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.onWarningContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
