import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/di.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/qr/qr_codec.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../data/datasources/local_data_source.dart';
import '../common/widgets.dart';
import 'notifications_cubit.dart';
import 'profile_cubit.dart';

/// Öğrenci profili — bilgiler, QR kodu, rozetler ve ayarlar.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ProfileCubit(),
      child: const _ProfileView(),
    );
  }
}

class _ProfileView extends StatelessWidget {
  const _ProfileView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Profil')),
        actions: [
          BlocProvider(
            create: (_) => NotificationsCubit(),
            child: BlocBuilder<NotificationsCubit, NotificationsState>(
              builder: (context, n) {
                return IconButton(
                  tooltip: tr('Bildirimler'),
                  onPressed: () => context.push('/notifications'),
                  icon: Badge(
                    isLabelVisible: n.unread > 0,
                    label: Text('${n.unread}'),
                    child: const Icon(Icons.notifications_none_rounded),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      body: BlocBuilder<ProfileCubit, ProfileState>(
        builder: (context, state) {
          if (state.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          final profile = state.profile;
          if (profile == null) {
            return EcoEmptyState(
              icon: Icons.person_off_rounded,
              title: tr('Profil bulunamadı'),
              message: tr(
                'Profilini oluşturduktan sonra burada QR kodunuzu görebilirsiniz.',
              ),
            );
          }
          final qr = context.read<ProfileCubit>().buildStudentQr();
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.spaceLg,
              AppTokens.spaceSm,
              AppTokens.spaceLg,
              AppTokens.spaceXl,
            ),
            children: [
              // Öğrenci bilgileri + avatar
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    child: Image.asset(
                      profile.avatar,
                      width: 56,
                      height: 56,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.person_rounded, size: 40),
                    ),
                  ),
                  const SizedBox(width: AppTokens.spaceMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.fullName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: AppTokens.space2Xs),
                        Text(
                          '${profile.className} · ${profile.schoolName}',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: AppTokens.space2Xs),
                        Text(
                          'ID: ${profile.id}',
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textMuted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceLg),
              const Divider(),
              const SizedBox(height: AppTokens.spaceLg),

              // Öğrenci QR kartı
              EcoCard(
                onTap: () {
                  final qrPayload = context
                      .read<ProfileCubit>()
                      .buildStudentQr();
                  if (qrPayload != null) {
                    context.push('/profile/student-qr', extra: qrPayload);
                  }
                },
                padding: const EdgeInsets.all(AppTokens.spaceLg),
                child: Row(
                  children: [
                    if (qr != null)
                      Container(
                        padding: const EdgeInsets.all(AppTokens.spaceSm),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(
                            AppTokens.radiusMd,
                          ),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: QrImageView(
                          data: QrCodec.encodeStudent(qr),
                          size: 88,
                          backgroundColor: Colors.white,
                        ),
                      ),
                    if (qr != null) const SizedBox(width: AppTokens.spaceLg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.qr_code_2_rounded,
                                color: AppColors.primaryDark,
                                size: 20,
                              ),
                              const SizedBox(width: AppTokens.spaceSm),
                              Expanded(
                                child: Text(
                                  tr('Öğrenci QR Kodum'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppTokens.spaceSm),
                          Text(
                            tr('Görevliye teslimatta bu kodu göster'),
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w600,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: AppTokens.spaceSm),
                          const Align(
                            alignment: Alignment.centerRight,
                            child: Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.textMuted,
                              size: 22,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),

              // Özet istatistikler
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      icon: Icons.stars_rounded,
                      label: tr('Toplam Puan'),
                      value: Formatters.point(state.balance),
                    ),
                  ),
                  const SizedBox(width: AppTokens.spaceMd),
                  Expanded(
                    child: StatCard(
                      icon: Icons.recycling_rounded,
                      label: tr('Geri Dönüştürülen'),
                      value: Formatters.weight(state.totalWeightGrams),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceLg),

              // Rozetler
              SectionTitle(
                tr('Başarılarım'),
                trailing: TextButton(
                  onPressed: () => context.push('/profile/achievements'),
                  child: Text(tr('Tümünü Gör')),
                ),
              ),
              if (state.achievements.isEmpty)
                EcoCard(
                  child: Text(
                    tr('Henüz rozet kazanmadın. İlk teslimatını tamamla!'),
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              else
                SizedBox(
                  height: 112,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: state.achievements.take(6).length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: AppTokens.spaceSm),
                    itemBuilder: (context, i) {
                      final a = state.achievements[i];
                      return Column(
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            padding: const EdgeInsets.all(AppTokens.spaceSm),
                            decoration: BoxDecoration(
                              color: AppColors.heartGreen,
                              borderRadius: BorderRadius.circular(
                                AppTokens.radiusLg,
                              ),
                            ),
                            child: Image.asset(
                              a.icon,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.emoji_events_rounded,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppTokens.spaceXs),
                          SizedBox(
                            width: 80,
                            child: Text(
                              tr(a.title),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              const SizedBox(height: AppTokens.spaceLg),

              // Ayarlar
              SectionTitle(tr('Ayarlar')),
              EcoCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    EcoListRow(
                      leading: const Icon(
                        Icons.edit_rounded,
                        color: AppColors.primaryDark,
                        size: 22,
                      ),
                      title: tr('Profili Düzenle'),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textMuted,
                      ),
                      onTap: () => context.push('/profile/edit'),
                      showDivider: true,
                    ),
                    EcoListRow(
                      leading: const Icon(
                        Icons.restart_alt_rounded,
                        color: AppColors.error,
                        size: 22,
                      ),
                      title: tr('Yerel Verileri Sıfırla'),
                      destructive: true,
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.error,
                      ),
                      onTap: () => _confirmReset(context),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('Tüm veriler silinsin mi?')),
        content: Text(
          tr(
            'Profilin, puan geçmişin, rozetlerin ve ödül siparişlerin bu cihazdan kalıcı olarak silinecek. Bu işlem geri alınamaz.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(tr('Vazgeç')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              await sl<LocalDataSource>().resetAll();
              if (context.mounted) {
                context.go('/');
              }
            },
            child: Text(tr('Sil')),
          ),
        ],
      ),
    );
  }
}
