import 'package:flutter/material.dart' hide MaterialType;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/qr/material_type.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/collection_record.dart';
import '../common/widgets.dart';
import 'history_cubit.dart';
import '../../core/l10n/app_strings.dart';

/// Geçmiş ekranı: filtreler + günlük toplamlar + liste.
class HistoryScreen extends StatelessWidget {
  HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Geçmiş')),
      ),
      body: BlocBuilder<HistoryCubit, HistoryState>(
        builder: (context, state) {
          return Column(
            children: [
              // Filtre satırı.
              Container(
                color: Colors.white,
                padding: EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      decoration: InputDecoration(
                        hintText: tr('Öğrenci adı veya ID ara…'),
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (v) =>
                          context.read<HistoryCubit>().setStudentQuery(v),
                    ),
                    SizedBox(height: 10),
                    SizedBox(
                      height: 34,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _chip(
                            context,
                            label: tr('Bugün'),
                            selected: state.range == HistoryRange.today,
                            onSelected: () => context
                                .read<HistoryCubit>()
                                .setRange(HistoryRange.today),
                          ),
                          _chip(
                            context,
                            label: tr('Son 7 gün'),
                            selected: state.range == HistoryRange.sevenDays,
                            onSelected: () => context
                                .read<HistoryCubit>()
                                .setRange(HistoryRange.sevenDays),
                          ),
                          _chip(
                            context,
                            label: tr('Tümü'),
                            selected: state.range == HistoryRange.all,
                            onSelected: () => context
                                .read<HistoryCubit>()
                                .setRange(HistoryRange.all),
                          ),
                          VerticalDivider(width: 18),
                          for (final m in MaterialType.values)
                            _chip(
                              context,
                              label: m.label,
                              selected: state.materialFilter == m,
                              onSelected: () =>
                                  context.read<HistoryCubit>().setMaterial(
                                        state.materialFilter == m ? null : m,
                                      ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: state.records.isEmpty
                    ? Center(
                        child: Text(
                          tr('Kayıt bulunamadı.'),
                          style: TextStyle(color: AppColors.textMuted),
                        ),
                      )
                    : ListView.builder(
                        padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: state.records.length,
                        itemBuilder: (context, i) {
                          final record = state.records[i];
                          final showDailyHeader = i == 0 ||
                              !_sameDay(
                                state.records[i - 1].createdAt,
                                record.createdAt,
                              );
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (showDailyHeader) ...[
                                SizedBox(height: 10),
                                Row(
                                  children: [
                                    Text(
                                      Formatters.date(record.createdAt),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primaryDark,
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'Toplam: ${Formatters.weight(
                                        _dayTotal(state, record),
                                      )}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 6),
                              ],
                              _RecordCard(record: record),
                            ],
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  int _dayTotal(HistoryState state, CollectionRecord record) {
    final day =
        DateTime(record.createdAt.year, record.createdAt.month, record.createdAt.day);
    return state.dailyTotalsGrams[day] ?? record.weightGrams;
  }

  Widget _chip(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onSelected,
  }) {
    return Padding(
      padding: EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onSelected(),
        visualDensity: VisualDensity.compact,
        selectedColor: Color(0xFFDFF3FE),
        labelStyle: TextStyle(
          fontWeight: FontWeight.w700,
          color: selected ? AppColors.primaryDark : AppColors.textMuted,
        ),
      ),
    );
  }
}

class _RecordCard extends StatelessWidget {
  _RecordCard({required this.record});

  final CollectionRecord record;

  @override
  Widget build(BuildContext context) {
    final color = materialColor(record.materialType);
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: EcoCard(
        padding: EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.15),
                  child: Text('♻️', style: TextStyle(fontSize: 16)),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record.studentName,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      Text(
                        record.className,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '+${Formatters.point(record.points)}',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: AppColors.accent,
                  ),
                ),
              ],
            ),
            SizedBox(height: 8),
            Text(
              '${record.materialType.label} · '
              '${Formatters.weight(record.weightGrams)} · '
              '${Formatters.dateTime(record.createdAt)}',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
