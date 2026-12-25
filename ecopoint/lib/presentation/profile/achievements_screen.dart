import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/achievement.dart';
import '../../data/repositories/achievement_service.dart';
import '../common/widgets.dart';
import 'profile_cubit.dart';

/// Başarılar ve rozetler — engelleri açıkça gösterir.
class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Başarılarım'))),
      body: BlocProvider(
        create: (_) => ProfileCubit(),
        child: BlocBuilder<ProfileCubit, ProfileState>(
          builder: (context, state) {
            if (state.loading) {
              return const Center(child: CircularProgressIndicator());
            }
            final unlockedIds = state.achievements.map((a) => a.id).toSet();
            return ListView(
              padding: const EdgeInsets.all(AppTokens.spaceLg),
              children: [
                EcoCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var i = 0; i < AchievementCatalog.all.length; i++)
                        _badgeRow(
                          definition: AchievementCatalog.all[i],
                          unlocked: state.achievements
                              .where(
                                (a) => a.id == AchievementCatalog.all[i].id,
                              )
                              .firstOrNull,
                          locked: !unlockedIds.contains(
                            AchievementCatalog.all[i].id,
                          ),
                          showDivider: i < AchievementCatalog.all.length - 1,
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _badgeRow({
    required AchievementDefinition definition,
    required Achievement? unlocked,
    required bool locked,
    required bool showDivider,
  }) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceLg,
        vertical: AppTokens.spaceMd,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            padding: const EdgeInsets.all(AppTokens.spaceSm),
            decoration: BoxDecoration(
              color: locked ? AppColors.surfaceMuted : AppColors.heartGreen,
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              border: Border.all(
                color: locked ? AppColors.border : AppColors.heartGreen,
              ),
            ),
            child: locked
                ? const Icon(
                    Icons.lock_rounded,
                    color: AppColors.textMuted,
                    size: 22,
                  )
                : Image.asset(
                    unlocked?.icon ?? definition.icon,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.emoji_events_rounded,
                      color: AppColors.primaryDark,
                    ),
                  ),
          ),
          const SizedBox(width: AppTokens.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(definition.title),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: locked ? AppColors.textMuted : AppColors.textDark,
                  ),
                ),
                const SizedBox(height: AppTokens.space2Xs),
                Text(
                  tr(definition.description),
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
                if (unlocked != null) ...[
                  const SizedBox(height: AppTokens.spaceXs),
                  Text(
                    tr('Kazanıldı: ') + Formatters.date(unlocked.unlockedAt),
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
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
