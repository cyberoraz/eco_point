import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/collection_receipt.dart';
import '../common/widgets.dart';
import 'dashboard_cubit.dart';

/// Ana sayfa: selamlama, puan, istatistikler, seviye ve son teslimatlar.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => DashboardCubit(),
      child: const _HomeView(),
    );
  }
}

class _HomeView extends StatelessWidget {
  const _HomeView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<DashboardCubit, DashboardState>(
          builder: (context, state) {
            return RefreshIndicator(
              onRefresh: () => context.read<DashboardCubit>().refresh(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppTokens.spaceLg,
                  AppTokens.spaceSm,
                  AppTokens.spaceLg,
                  28,
                ),
                children: [
                  _greeting(context, state),
                  const SizedBox(height: AppTokens.spaceXl),
                  PointsBalanceCard(
                    points: state.balance,
                    onTap: () => context.go('/points'),
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: StatCard(
                          icon: Icons.recycling_rounded,
                          label: tr('Toplam Atık'),
                          value: Formatters.weight(state.totalWeightGrams),
                        ),
                      ),
                      const SizedBox(width: AppTokens.spaceMd),
                      Expanded(
                        child: StatCard(
                          icon: Icons.calendar_month_rounded,
                          label: tr('Bu Hafta'),
                          value:
                              '${Formatters.gramsToKg(state.weekWeightGrams).toStringAsFixed(1).replaceAll('.', ',')} / ${AppConstants.weeklyGoalKg} kg',
                          color: AppColors.infoContainer,
                          progress: state.goalProgress,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.spaceSm),
                  Text(
                    tr('Karbon tasarrufu: {değer} (varsayımsal tahmin)', {
                      'değer': Formatters.carbon(state.carbonKg),
                    }),
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceLg),
                  _levelCard(state),
                  const SizedBox(height: AppTokens.spaceLg),
                  _scanButton(context),
                  const SizedBox(height: AppTokens.spaceSm),
                  _aiCameraButton(context),
                  const SizedBox(height: AppTokens.spaceXl),
                  SectionTitle(
                    tr('Son Teslimatlar'),
                    trailing: TextButton(
                      onPressed: () => context.go('/points'),
                      child: Text(
                        tr('Tümünü Gör →'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceXs),
                  if (state.recentReceipts.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.spaceLg,
                        vertical: AppTokens.spaceXl,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        tr(
                          'Henüz teslimat yok. QR kodu okutup ilk puanını kazan!',
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                        border: Border.all(color: AppColors.border),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (var i = 0; i < state.recentReceipts.length; i++)
                            _receiptTile(
                              state.recentReceipts[i],
                              showDivider: i < state.recentReceipts.length - 1,
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _greeting(BuildContext context, DashboardState state) {
    final name =
        state.profile?.fullName.split(' ').first ?? tr('Eco Kahramanı');
    final subtitle = state.profile != null
        ? '${state.profile!.className} · ${state.profile!.schoolName}'
        : tr('Doğa seninle daha temiz!');
    final unread = state.unreadNotifications;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Merhaba, {ad}! 👋', {'ad': name}),
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 23,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: AppTokens.spaceXs),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton(
              tooltip: tr('Bildirimler'),
              onPressed: () => context.push('/notifications'),
              icon: const Icon(
                Icons.notifications_none_rounded,
                color: AppColors.textDark,
                size: 26,
              ),
            ),
            if (unread > 0)
              Positioned(
                right: 6,
                top: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  constraints: const BoxConstraints(minWidth: 17),
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: Text(
                    unread > 9 ? '9+' : '$unread',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _levelCard(DashboardState state) {
    final thresholds = AppConstants.levelThresholdsKg;
    final nextKg = state.levelNumber < thresholds.length
        ? thresholds[state.levelNumber]
        : thresholds.last;
    final currentKg = Formatters.gramsToKg(state.totalWeightGrams)
        .toStringAsFixed(1)
        .replaceAll('.', ',');
    return EcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.heartGreen,
                  borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                ),
                child: const Icon(
                  Icons.park_rounded,
                  color: AppColors.primaryDark,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppTokens.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('Seviyen'),
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      tr(state.levelName),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppTokens.spaceSm),
              Text(
                '$currentKg / $nextKg kg',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceMd),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: state.levelProgress,
              minHeight: 6,
              backgroundColor: AppColors.surfaceMuted,
              color: AppColors.accent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _scanButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: AppTokens.controlHeight,
      child: FilledButton.icon(
        onPressed: () => context.push('/scan'),
        icon: const Icon(Icons.qr_code_scanner_rounded),
        label: Text(tr('QR Tara')),
      ),
    );
  }

  /// Ana sayfadan AI Kamera sayfasına giriş satırı.
  Widget _aiCameraButton(BuildContext context) {
    return EcoCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceLg,
        vertical: AppTokens.spaceMd,
      ),
      onTap: () => context.push('/ai-camera'),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.heartGreen,
              borderRadius: BorderRadius.circular(AppTokens.radiusSm),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.primaryDark,
              size: 21,
            ),
          ),
          const SizedBox(width: AppTokens.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('AI Kamera'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: AppTokens.space2Xs),
                Text(
                  tr(
                    'Atığı fotoğrafla: doğada kaç yılda kaybolur, ne kadar zarar verir?',
                  ),
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppTokens.spaceSm),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textMuted,
            size: 22,
          ),
        ],
      ),
    );
  }

  Widget _receiptTile(CollectionReceipt r, {required bool showDivider}) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceLg,
        vertical: AppTokens.spaceMd,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(AppTokens.radiusSm),
            ),
            child: Image.asset(
              r.materialType.emojiAsset,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Icon(
                Icons.recycling_rounded,
                color: AppColors.primaryDark,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: AppTokens.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.isMultiItem
                      ? '${tr('Otomat Teslimatı')} · ${Formatters.weight(r.weightGrams)}'
                      : '${r.materialType.label} · ${Formatters.weight(r.weightGrams)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: AppTokens.space2Xs),
                Text(
                  Formatters.date(r.createdAt.toLocal()),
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
            '+${Formatters.point(r.points)}',
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              color: AppColors.primaryDark,
              fontSize: 14,
            ),
          ),
        ],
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
}
