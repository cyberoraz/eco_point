import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/reward.dart';
import '../../domain/usecases/purchase_reward_usecase.dart';
import '../common/widgets.dart';
import 'rewards_cubit.dart';

/// Ödül mağazası — tamamen yerel satın alma.
class StoreScreen extends StatelessWidget {
  const StoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => RewardsCubit(),
      child: const _StoreView(),
    );
  }
}

class _StoreView extends StatelessWidget {
  const _StoreView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Ödül Mağazası')),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: AppTokens.spaceLg),
            child: Icon(
              Icons.shopping_bag_outlined,
              color: AppColors.primaryDark,
            ),
          ),
        ],
      ),
      body: BlocBuilder<RewardsCubit, RewardsState>(
        builder: (context, state) {
          if (state.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.spaceLg,
              AppTokens.spaceSm,
              AppTokens.spaceLg,
              28,
            ),
            children: [
              PointsBalanceCard(
                points: state.balance,
                title: tr('Mevcut Puanın'),
                icon: Icons.star_rounded,
                trailing: const Icon(
                  Icons.stars_rounded,
                  color: AppColors.warning,
                  size: 30,
                ),
              ),
              const SizedBox(height: AppTokens.spaceXl),
              if (state.catalog.isEmpty)
                EcoEmptyState(
                  icon: Icons.storefront_rounded,
                  title: tr('Mağaza şu an boş'),
                  message: tr(
                    'Ödüller okul yetkilileri tarafından tanımlanır.',
                  ),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: AppTokens.spaceMd,
                    crossAxisSpacing: AppTokens.spaceMd,
                    mainAxisExtent: 242,
                  ),
                  itemCount: state.catalog.length,
                  itemBuilder: (context, i) {
                    final reward = state.catalog[i];
                    return _RewardCard(
                      reward: reward,
                      balance: state.balance,
                      onBuy: () => _confirmPurchase(context, reward),
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmPurchase(BuildContext context, Reward item) async {
    final cubit = context.read<RewardsCubit>();
    final reward = cubit.state.catalog
        .where((r) => r.id == item.id)
        .firstOrNull;
    if (reward == null) {
      return;
    }
    final outerContext = context;
    final balance = cubit.state.balance;

    final canAfford = balance >= reward.pointsCost;
    final inStock = reward.stock > 0 && reward.isActive;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr(reward.name)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr(reward.description)),
            const SizedBox(height: AppTokens.spaceMd),
            Text(
              tr('Fiyat: {puan} puan', {
                'puan': Formatters.point(reward.pointsCost),
              }),
            ),
            const SizedBox(height: AppTokens.spaceXs),
            Text(
              tr('Bakiye: {puan} puan', {'puan': Formatters.point(balance)}),
            ),
            const SizedBox(height: AppTokens.spaceXs),
            Text(
              inStock
                  ? tr('Stok: {adet} adet', {'adet': '${reward.stock}'})
                  : tr('Stokta yok'),
              style: TextStyle(
                color: inStock ? AppColors.textDark : AppColors.error,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (!inStock) ...[
              const SizedBox(height: AppTokens.spaceMd),
              _notice(tr('Bu ürün şu an satın alınamaz.')),
            ],
            if (inStock && !canAfford) ...[
              const SizedBox(height: AppTokens.spaceMd),
              _notice(
                tr(
                  'Yetersiz puan! {eksik puan} puandan fazlasına ihtiyacın var.',
                  {'eksik puan': Formatters.point(reward.pointsCost - balance)},
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(tr('Kapat')),
          ),
          if (inStock && canAfford)
            FilledButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                PurchaseOutcome outcome;
                try {
                  outcome = await PurchaseRewardUseCase().execute(
                    rewardId: reward.id,
                  );
                } catch (_) {
                  outcome = PurchaseOutcome.failure('unknown');
                }
                if (!outerContext.mounted) {
                  return;
                }
                if (outcome.success) {
                  showPointsSnack(
                    outerContext,
                    message:
                        '${tr('{ödül adı} ödülü alındı!', {'ödül adı': tr(reward.name)})} '
                        '${tr('Öğretmeninden teslim alabilirsin 🎁')}',
                  );
                } else {
                  final reason = switch (outcome.failureReason) {
                    'insufficient_points' => tr('Yetersiz puan bakiyesi.'),
                    'out_of_stock' => tr('Ürün stokta yok.'),
                    'inactive' => tr('Ürün satışta değil.'),
                    'invalid_quantity' => tr('Geçersiz adet.'),
                    'not_found' => tr('Ürün bulunamadı.'),
                    _ => tr('Satın alma tamamlanamadı. Lütfen tekrar dene.'),
                  };
                  showPointsSnack(
                    outerContext,
                    message: reason,
                    success: false,
                  );
                }
              },
              child: Text(tr('Satın Al')),
            ),
        ],
      ),
    );
  }

  Widget _notice(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceMd,
        vertical: AppTokens.spaceSm,
      ),
      decoration: BoxDecoration(
        color: AppColors.errorContainer,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
      ),
      child: Text(
        message,
        style: const TextStyle(
          color: AppColors.onErrorContainer,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _RewardCard extends StatelessWidget {
  const _RewardCard({
    required this.reward,
    required this.balance,
    required this.onBuy,
  });

  final Reward reward;
  final int balance;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final purchasable = reward.isActive && reward.stock > 0;
    final canAfford = balance >= reward.pointsCost;
    final canBuy = purchasable && canAfford;

    return EcoCard(
      onTap: onBuy,
      padding: const EdgeInsets.all(AppTokens.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              ),
              alignment: Alignment.center,
              padding: const EdgeInsets.all(AppTokens.spaceSm),
              child: Image.asset(
                reward.imagePath,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.card_giftcard_rounded,
                  size: 42,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppTokens.spaceMd),
          Text(
            tr(reward.name),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: AppTokens.spaceXs),
          Row(
            children: [
              const Icon(
                Icons.star_rounded,
                color: AppColors.warning,
                size: 17,
              ),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  tr('{puan} puan', {
                    'puan': Formatters.point(reward.pointsCost),
                  }),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: AppColors.primaryDark,
                    fontSize: 14,
                  ),
                ),
              ),
              if (!purchasable)
                Tooltip(
                  message: tr('Stokta yok'),
                  child: const Icon(
                    Icons.block_rounded,
                    color: AppColors.error,
                    size: 16,
                  ),
                )
              else if (!canAfford)
                Tooltip(
                  message: tr('Yetersiz puan'),
                  child: const Icon(
                    Icons.lock_rounded,
                    color: AppColors.warning,
                    size: 16,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceMd),
          SizedBox(
            width: double.infinity,
            height: AppTokens.compactControlHeight,
            child: FilledButton(
              onPressed: onBuy,
              style: FilledButton.styleFrom(
                backgroundColor: canBuy
                    ? AppColors.primary
                    : AppColors.surfaceMuted,
                foregroundColor: canBuy ? Colors.white : AppColors.textMuted,
                disabledBackgroundColor: AppColors.surfaceMuted,
                disabledForegroundColor: AppColors.textMuted,
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, AppTokens.compactControlHeight),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                  side: canBuy
                      ? BorderSide.none
                      : const BorderSide(color: AppColors.border),
                ),
                textStyle: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              child: Text(tr('Satın Al')),
            ),
          ),
        ],
      ),
    );
  }
}
