import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/di.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/collection_receipt.dart';
import '../../data/models/point_transaction.dart';
import '../../data/repositories/receipts_repository.dart';
import '../common/widgets.dart';
import 'history_cubit.dart';

/// Puan geçmişi: teslimat (earn) ve ödül (spend) hareketleri.
class PointsHistoryScreen extends StatelessWidget {
  const PointsHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => HistoryCubit(),
      child: const _HistoryView(),
    );
  }
}

class _HistoryView extends StatelessWidget {
  const _HistoryView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Puan Geçmişi'))),
      body: BlocBuilder<HistoryCubit, List<PointTransaction>>(
        builder: (context, txs) {
          if (txs.isEmpty) {
            return EcoEmptyState(
              icon: Icons.receipt_long_rounded,
              title: tr('Henüz puan yok'),
              message: tr('Atık teslim ederek ilk puanını kazan!'),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(AppTokens.spaceLg),
            children: [
              EcoCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < txs.length; i++)
                      _txRow(context, txs[i], showDivider: i < txs.length - 1),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _txRow(
    BuildContext context,
    PointTransaction tx, {
    required bool showDivider,
  }) {
    final isEarn = tx.type == PointTxType.earn;
    final amountColor = isEarn
        ? AppColors.primaryDark
        : AppColors.onWarningContainer;
    final row = InkWell(
      onTap: () => _showDetail(context, tx),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.spaceLg,
          vertical: AppTokens.spaceMd,
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: isEarn
                    ? AppColors.heartGreen
                    : AppColors.warningContainer,
                borderRadius: BorderRadius.circular(AppTokens.radiusSm),
              ),
              child: Icon(
                isEarn ? Icons.recycling_rounded : Icons.storefront_rounded,
                size: 20,
                color: isEarn
                    ? AppColors.primaryDark
                    : AppColors.onWarningContainer,
              ),
            ),
            const SizedBox(width: AppTokens.spaceMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    localizeStoredText(tx.description),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: AppTokens.space2Xs),
                  Text(
                    Formatters.dateTime(tx.createdAt),
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppTokens.spaceSm),
            Text(
              isEarn
                  ? '+${Formatters.point(tx.points)}'
                  : '−${Formatters.point(tx.points)}',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 14.5,
                color: amountColor,
              ),
            ),
          ],
        ),
      ),
    );
    if (!showDivider) return row;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        row,
        const Divider(
          height: 1,
          indent: AppTokens.spaceLg,
          endIndent: AppTokens.spaceLg,
        ),
      ],
    );
  }

  void _showDetail(BuildContext context, PointTransaction tx) {
    final isEarn = tx.type == PointTxType.earn;
    CollectionReceipt? receipt;
    if (tx.type == PointTxType.earn) {
      final candidates = sl<ReceiptsRepository>().all().where(
        (r) => r.transactionId == tx.sourceTransactionId,
      );
      receipt = candidates.isEmpty ? null : candidates.first;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppTokens.spaceXl,
            AppTokens.spaceXs,
            AppTokens.spaceXl,
            AppTokens.spaceXl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isEarn
                          ? AppColors.heartGreen
                          : AppColors.warningContainer,
                      borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                    ),
                    child: Icon(
                      isEarn
                          ? Icons.recycling_rounded
                          : Icons.storefront_rounded,
                      size: 20,
                      color: isEarn
                          ? AppColors.primaryDark
                          : AppColors.onWarningContainer,
                    ),
                  ),
                  const SizedBox(width: AppTokens.spaceMd),
                  Expanded(
                    child: Text(
                      isEarn ? tr('Teslimat Puanı') : tr('Ödül Harcaması'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceLg),
              _line(tr('Açıklama'), localizeStoredText(tx.description)),
              _line(tr('Tarih'), Formatters.dateTime(tx.createdAt)),
              _line(tr('İşlem ID'), tx.sourceTransactionId ?? tx.id),
              if (receipt != null) ...[
                if (receipt.isMultiItem) ...[
                  _line(tr('Otomat Teslimatı'), '${receipt.items!.length} ×'),
                  for (final item in receipt.items!)
                    _line(
                      '   ${item.materialType.label}',
                      '${Formatters.weight(item.weightGrams)} · +${Formatters.point(item.points)}',
                    ),
                ] else
                  _line(tr('Atık Türü'), receipt.materialType.label),
                _line(tr('Ağırlık'), Formatters.weight(receipt.weightGrams)),
                _line(tr('Puan'), Formatters.point(receipt.points)),
                _line(
                  tr('EcoPoint\'e Aktarma'),
                  Formatters.dateTime(receipt.importedAt),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _line(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
