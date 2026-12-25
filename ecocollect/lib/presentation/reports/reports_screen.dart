import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart' hide MaterialType;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_constants.dart';
import '../../core/qr/material_type.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../domain/usecases/reports_service.dart';
import '../common/widgets.dart';
import 'reports_cubit.dart';
import '../../core/l10n/app_strings.dart';

/// Raporlar: haftalık bar + malzeme dağılımı pie + genel toplam.
class ReportsScreen extends StatelessWidget {
  ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Raporlar'))),
      body: BlocBuilder<ReportsCubit, ReportsState>(
        builder: (context, state) {
          return ListView(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      label: tr('Teslimat'),
                      value: Formatters.point(state.totalRecords),
                      icon: Icons.countertops_outlined,
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: StatCard(
                      label: tr('Toplam ağırlık'),
                      value: Formatters.weight(state.totalWeightGrams),
                      icon: Icons.scale_outlined,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      label: tr('Dağıtılan puan'),
                      value: Formatters.point(state.totalPoints),
                      icon: Icons.stars_outlined,
                      color: AppColors.accent,
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: StatCard(
                      label: tr('CO₂ tasarrufu*'),
                      value: Formatters.carbon(state.carbonKg)
                          .replaceAll(' kg CO₂', ' kg'),
                      icon: Icons.eco_outlined,
                      color: Color(0xFF16A34A),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 18),

              // Haftalık sütun grafiği.
              SectionTitle(title: tr('Bu hafta (kg)')),
              SizedBox(height: 8),
              EcoCard(
                padding: EdgeInsets.fromLTRB(8, 16, 16, 8),
                child: SizedBox(
                  height: 210,
                  child: _WeekBarChart(week: state.week),
                ),
              ),
              SizedBox(height: 18),

              // Malzeme dağılımı.
              SectionTitle(title: tr('Atık türü dağılımı (kg)')),
              SizedBox(height: 8),
              EcoCard(
                padding: EdgeInsets.all(16),
                child: _MaterialPie(distribution: state.distribution),
              ),
              SizedBox(height: 14),
              Text(
                '* ${AppConstants.carbonDisclaimer}',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _WeekBarChart extends StatelessWidget {
  _WeekBarChart({required this.week});

  final List<DaySummary> week;

  @override
  Widget build(BuildContext context) {
    final dayLabels = [tr('Pzt'), tr('Sal'), tr('Çar'), tr('Per'), tr('Cum'), tr('Cmt'), tr('Paz')];
    return BarChart(
      BarChartData(
        maxY: _maxY(),
        gridData: FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, _) {
                final i = value.toInt();
                if (i < 0 || i >= dayLabels.length) {
                  return SizedBox.shrink();
                }
                return Text(
                  dayLabels[i],
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: List.generate(week.length, (i) {
          final kg = week[i].weightGrams / 1000.0;
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: kg,
                color: AppColors.primary,
                width: 22,
                borderRadius: BorderRadius.circular(6),
              ),
            ],
          );
        }),
      ),
    );
  }

  double _maxY() {
    var max = 0.0;
    for (final d in week) {
      final kg = d.weightGrams / 1000.0;
      if (kg > max) {
        max = kg;
      }
    }
    if (max == 0) {
      return 5;
    }
    return (max * 1.2).ceilToDouble();
  }
}

class _MaterialPie extends StatelessWidget {
  _MaterialPie({required this.distribution});

  final Map<MaterialType, int> distribution;

  @override
  Widget build(BuildContext context) {
    final total =
        distribution.values.fold(0, (sum, v) => sum + v);
    if (total == 0) {
      return Text(
        tr('Veri yok.'),
        style: TextStyle(color: AppColors.textMuted),
      );
    }
    final sections = <PieChartSectionData>[];
    for (final m in MaterialType.values) {
      final grams = distribution[m] ?? 0;
      if (grams == 0) {
        continue;
      }
      final pct = grams / total * 100;
      sections.add(
        PieChartSectionData(
          value: grams.toDouble(),
          color: materialColor(m),
          title: '${m.label} %${pct.round()}',
          titleStyle: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
          radius: 58,
        ),
      );
    }
    return SizedBox(
      height: 210,
      child: PieChart(
        PieChartData(
          sections: sections,
          sectionsSpace: 4,
          centerSpaceRadius: 36,
        ),
      ),
    );
  }
}
