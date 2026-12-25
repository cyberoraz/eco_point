import 'package:flutter/material.dart' hide MaterialType;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/collection_record.dart';
import '../../data/models/collector_profile.dart';
import '../collector/collector_cubit.dart';
import '../common/widgets.dart';
import 'home_cubit.dart';
import '../../core/l10n/app_strings.dart';

class HomeScreen extends StatelessWidget {
  HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _HomeAppBar(),
      body: BlocBuilder<HomeCubit, HomeState>(
        builder: (context, state) {
          return ListView(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              BlocBuilder<CollectorCubit, CollectorCubitState>(
                builder: (context, collector) => Column(
                  children: [
                    _CollectorGreeting(profile: collector.profile),
                    SizedBox(height: 14),
                    CollectorBanner(
                      location: collector.profile?.collectionPoint ?? '',
                    ),
                  ],
                ),
              ),
              SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      label: tr('Bugünkü Teslimat'),
                      value: Formatters.weight(state.todayWeightGrams),
                      icon: Icons.recycling_rounded,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: StatCard(
                      label: tr('Bu Hafta'),
                      value: Formatters.weight(state.weekWeightGrams),
                      icon: Icons.calendar_month_rounded,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 14),
              EcoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          tr('Haftalık İstatistik'),
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            color: AppColors.textDark,
                          ),
                        ),
                        Spacer(),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Color(0xFFDFF3FE),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            Formatters.weight(state.weekWeightGrams),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 14),
                    _WeekBars(values: state.weekDailyGrams),
                  ],
                ),
              ),
              SizedBox(height: 16),
              GradientActionButton(
                label: tr('Yeni Teslimat'),
                icon: Icons.qr_code_scanner_rounded,
                onPressed: () => context.go('/collect'),
              ),
              SizedBox(height: 14),
              SectionTitle(
                title: tr('Son İşlemler'),
                trailing: TextButton(
                  onPressed: () => context.go('/history'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primaryDark,
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    tr('Tümünü Gör →'),
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                ),
              ),
              SizedBox(height: 4),
              if (state.recent.isEmpty)
                EcoCard(
                  child: SizedBox(
                    height: 64,
                    child: Center(
                      child: Text(
                        tr('Henüz teslimat yok. İlk öğrenci QR kodunu okut.'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                )
              else
                ...state.recent.map(
                  (r) => Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: _RecordTile(record: r),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Haftalık günlük ağırlık dağılımı (Pzt..Paz) mini sütun grafiği.
class _WeekBars extends StatelessWidget {
  _WeekBars({required this.values});

  final List<int> values;

  static List<String> get _days => [tr('Pzt'), tr('Sal'), tr('Çar'), tr('Per'), tr('Cum'), tr('Cmt'), tr('Paz')];

  @override
  Widget build(BuildContext context) {
    final todayIndex = DateTime.now().weekday - 1;
    var maxValue = 0;
    for (final v in values) {
      if (v > maxValue) {
        maxValue = v;
      }
    }
    return SizedBox(
      height: 96,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(7, (i) {
          final v = i < values.length ? values[i] : 0;
          final ratio = maxValue <= 0 ? 0.0 : v / maxValue;
          final barHeight = 8.0 + 58.0 * ratio;
          final isToday = i == todayIndex;
          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(
                  width: 16,
                  height: barHeight,
                  decoration: BoxDecoration(
                    color: v > 0
                        ? (isToday
                              ? AppColors.primaryDark
                              : AppColors.primary.withValues(alpha: 0.55))
                        : Color(0xFFDFF0FC),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(6),
                      bottom: Radius.circular(3),
                    ),
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  _days[i],
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
                    color: isToday
                        ? AppColors.primaryDark
                        : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

/// Onboarding'de girilen görevli adını ana sayfada gösterir.
class _CollectorGreeting extends StatelessWidget {
  _CollectorGreeting({this.profile});

  final CollectorProfile? profile;

  @override
  Widget build(BuildContext context) {
    final fullName = profile?.fullName.trim() ?? '';
    final name = fullName.isEmpty
        ? tr('Görevli')
        : fullName.split(RegExp(r'\s+')).first;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Merhaba, $name! 👋',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 23,
                  color: AppColors.textDark,
                ),
              ),
              SizedBox(height: 2),
              Text(
                tr('Bugün de doğa için birlikteyiz.'),
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: Color(0xFFDCECF9)),
          ),
          child: Padding(
            padding: EdgeInsets.all(9),
            child: Icon(
              Icons.notifications_none_rounded,
              color: AppColors.textDark,
              size: 24,
            ),
          ),
        ),
      ],
    );
  }
}

class _HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  _HomeAppBar();

  @override
  Size get preferredSize => Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Row(
        children: [
          Image.asset(
            'assets/images/logo_truck.png',
            width: 34,
            height: 34,
            errorBuilder: (_, _, _) => Icon(Icons.local_shipping),
          ),
          SizedBox(width: 8),
          Text('EcoCollect'),
        ],
      ),
    );
  }
}

class _RecordTile extends StatelessWidget {
  _RecordTile({required this.record});

  final CollectionRecord record;

  @override
  Widget build(BuildContext context) {
    return EcoCard(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_rounded,
              color: AppColors.accent,
              size: 24,
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${record.studentName} · ${Formatters.weight(record.weightGrams)}',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: AppColors.textDark,
                  ),
                ),
                SizedBox(height: 3),
                Row(
                  children: [
                    Text(
                      '${Formatters.point(record.points)} puan',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.accent,
                        fontSize: 12.5,
                      ),
                    ),
                    SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '· ${record.materialType.label}',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(width: 8),
          Text(
            Formatters.time(record.createdAt),
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
