import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/app_notification.dart';
import '../common/widgets.dart';
import 'notifications_cubit.dart';

/// Uygulama içi bildirimler (yerel).
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => NotificationsCubit()..markAllRead(),
      child: BlocBuilder<NotificationsCubit, NotificationsState>(
        builder: (context, state) {
          return Scaffold(
            appBar: AppBar(title: Text(tr('Bildirimler'))),
            body: state.items.isEmpty
                ? EcoEmptyState(
                    icon: Icons.notifications_none_rounded,
                    title: tr('Bildirim yok'),
                    message: tr(
                      'Puan kazandığında ve rozet takıldığında bildirimler burada görünür.',
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.all(AppTokens.spaceLg),
                    children: [
                      EcoCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (var i = 0; i < state.items.length; i++)
                              _notificationRow(
                                state.items[i],
                                showDivider: i < state.items.length - 1,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
          );
        },
      ),
    );
  }

  Widget _notificationRow(AppNotification n, {required bool showDivider}) {
    final isBadge = n.title.startsWith('Yeni rozet');
    final isReward = n.title.startsWith('Ödül');
    final iconColor = isBadge
        ? AppColors.onWarningContainer
        : isReward
        ? AppColors.onErrorContainer
        : AppColors.primaryDark;
    final background = isBadge
        ? AppColors.warningContainer
        : isReward
        ? AppColors.errorContainer
        : AppColors.heartGreen;
    final icon = isBadge
        ? Icons.emoji_events_rounded
        : isReward
        ? Icons.card_giftcard_rounded
        : Icons.recycling_rounded;

    final row = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceLg,
        vertical: AppTokens.spaceMd,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(AppTokens.radiusSm),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: AppTokens.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  localizeStoredText(n.title),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: AppTokens.space2Xs),
                Text(
                  localizeStoredText(n.message),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceXs),
                Text(
                  Formatters.dateTime(n.createdAt),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (!n.isRead) ...[
            const SizedBox(width: AppTokens.spaceSm),
            const Padding(
              padding: EdgeInsets.only(top: AppTokens.spaceXs),
              child: Icon(Icons.circle, size: 8, color: AppColors.primary),
            ),
          ],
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
