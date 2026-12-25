import 'package:flutter/material.dart' hide MaterialType;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/qr/material_type.dart';
import '../../core/qr/qr_payload.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../domain/usecases/create_collection_usecase.dart';
import '../common/widgets.dart' as widgets;
import 'weighing_cubit.dart';
import '../../core/l10n/app_strings.dart';

/// Tartım ekranı: malzeme seçimi + elle kilogram girişi + canlı puan önizleme.
class WeighingScreen extends StatelessWidget {
  WeighingScreen({super.key, required this.student});

  final StudentQrPayload student;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<WeighingCubit>(
      create: (_) => WeighingCubit(),
      child: _WeighingView(student: student),
    );
  }
}

class _WeighingView extends StatefulWidget {
  _WeighingView({required this.student});

  final StudentQrPayload student;

  @override
  State<_WeighingView> createState() => _WeighingViewState();
}

class _WeighingViewState extends State<_WeighingView> {
  late final TextEditingController _weightCtrl;
  final FocusNode _weightFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _weightCtrl = TextEditingController();
    context.read<WeighingCubit>().initForStudent(widget.student);
  }

  @override
  void dispose() {
    _weightCtrl.dispose();
    _weightFocus.dispose();
    super.dispose();
  }

  void _appendDigit(String d) {
    final cubit = context.read<WeighingCubit>();
    if (cubit.state.isSaving) {
      return;
    }
    final next = _weightCtrl.text + d;
    if (next.length > 9) {
      return;
    }
    _setWeight(next);
  }

  void _backspace() {
    final cubit = context.read<WeighingCubit>();
    if (cubit.state.isSaving || _weightCtrl.text.isEmpty) {
      return;
    }
    _setWeight(_weightCtrl.text.substring(0, _weightCtrl.text.length - 1));
  }

  void _setWeight(String text) {
    setState(() => _weightCtrl.text = text);
    context.read<WeighingCubit>().setWeightText(text);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          context.go('/collect');
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: Icon(Icons.arrow_back_rounded),
            onPressed: () => context.go('/collect'),
          ),
          title: Text(tr('Yeni Teslimat')),
        ),
        body: BlocConsumer<WeighingCubit, WeighingState>(
          listener: (context, state) {
            if (state.status == WeighingStatus.done && state.receipt != null) {
              context.pushReplacement('/collect/result', extra: state.receipt);
            }
            if (state.failureReason != null) {
              widgets.showEcoSnack(
                context,
                _failureMessage(state.failureReason!),
                error: true,
              );
            }
          },
          builder: (context, state) {
            final student = state.student ?? widget.student;
            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 560),
                child: ListView(
                  padding: EdgeInsets.fromLTRB(16, 6, 16, 28),
                  children: [
                    // Öğrenci doğrulama kartı.
                    Container(
                      padding: EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Color(0xFFEAF6FF),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Color(0xFFCDEBFF)),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: AppColors.primary,
                            child: Icon(
                              Icons.school_rounded,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${student.name} · ${student.className}',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                SizedBox(height: 3),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.check_circle_rounded,
                                      color: AppColors.accent,
                                      size: 16,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      tr('Öğrenci Doğrulandı'),
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.accent,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 16),

                    // Malzeme seçimi.
                    Text(
                      tr('Atık Türü Seçin'),
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        color: AppColors.textDark,
                      ),
                    ),
                    SizedBox(height: 10),
                    Row(
                      children: [
                        for (final type in state.activeMaterials) ...[
                          Expanded(child: _materialTile(type, state, state.isSaving)),
                          if (type != state.activeMaterials.last)
                            SizedBox(width: 8),
                        ],
                      ],
                    ),
                    SizedBox(height: 16),

                    // Ağırlık girişi.
                    Text(
                      tr('Ağırlık (kg)'),
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        color: AppColors.textDark,
                      ),
                    ),
                    SizedBox(height: 10),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Color(0xFFD3E8F6)),
                        boxShadow: [
                          BoxShadow(
                            color: Color(0xFF1C7DD6).withValues(alpha: 0.05),
                            blurRadius: 10,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.scale_rounded,
                            color: AppColors.primaryDark,
                            size: 26,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _weightCtrl.text.isEmpty ? '0,0' : _weightCtrl.text,
                              style: TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                          Text(
                            'kg',
                            style: TextStyle(
                              fontSize: 18,
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 10),
                    _numericKeyboard(state.isSaving),
                    SizedBox(height: 14),

                    // Hesaplanan puan.
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: Color(0xFFEAF7FF),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Color(0xFFCDEBFF)),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.star_rounded,
                            color: Color(0xFFF59E0B),
                            size: 28,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              tr('Hesaplanan Puan'),
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                          Text(
                            state.previewPoints == null
                                ? '—'
                                : '${Formatters.point(state.previewPoints!)} puan',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 20,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 16),
                    widgets.GradientActionButton(
                      label: state.isSaving
                          ? tr('Kaydediliyor…')
                          : tr('Kaydet ve Makbuz QR Göster'),
                      icon: Icons.save_rounded,
                      loading: state.isSaving,
                      onPressed: state.selectedMaterial == null || state.isSaving
                          ? null
                          : () => context.read<WeighingCubit>().submit(),
                    ),
                    SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _materialTile(MaterialType type, WeighingState state, bool locked) {
    final selected = state.selectedMaterial == type;
    return GestureDetector(
      onTap: locked
          ? null
          : () => context.read<WeighingCubit>().selectMaterial(type),
      child: AnimatedContainer(
        duration: Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(vertical: 10, horizontal: 2),
        decoration: BoxDecoration(
          color: selected ? Color(0xFFDFF3FE) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.primary : Color(0xFFD9ECF9),
            width: selected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Color(0xFF1C7DD6).withValues(alpha: 0.05),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              type.emojiAsset,
              width: 30,
              height: 30,
              errorBuilder: (_, _, _) =>
                  Icon(Icons.recycling, color: AppColors.primaryDark),
            ),
            SizedBox(height: 6),
            Text(
              type.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: selected ? AppColors.primaryDark : AppColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _numericKeyboard(bool locked) {
    final keys = [
      '7', '8', '9',
      '4', '5', '6',
      '1', '2', '3',
      ',', '0', 'DEL',
    ];
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      childAspectRatio: 2.9,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      children: keys.map((k) => _key(k, locked)).toList(),
    );
  }

  Widget _key(String k, bool locked) {
    final isDel = k == 'DEL';
    return Material(
      color: isDel ? Color(0xFFFFE4E6) : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: locked ? null : () => isDel ? _backspace() : _appendDigit(k),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: isDel ? null : Border.all(color: Color(0xFFE4F0FA)),
          ),
          child: Center(
            child: isDel
                ? Icon(Icons.backspace_outlined, color: Color(0xFFB91C1C))
                : Text(
                    k,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textDark,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  String _failureMessage(String reason) => switch (reason) {
    'select_material' => tr('Önce atık türünü seçin.'),
    'invalid_weight' => tr('Ağırlık geçersiz; sayı girin.'),
    'weight_too_low' => tr('Ağırlık en az {min ağırlık} olmalı.', {
      'min ağırlık':
          CreateCollectionUseCase.formatWeight(AppConstants.minWeightGrams),
    }),
    'weight_too_high' => tr('Tek seferde en fazla {max ağırlık} kabul ediliyor.', {
      'max ağırlık':
          CreateCollectionUseCase.formatWeight(AppConstants.maxWeightGrams),
    }),
    'material_inactive' => tr('Bu atık türü devre dışı; ayarlardan bakın.'),
    'invalid_rate' => tr('Puan oranı geçersiz; ayarlardan kontrol edin.'),
    'save_failed' => tr('Teslimat kaydedilemedi; tekrar deneyin.'),
    _ => tr('Teslimat kaydedilemedi; tekrar deneyin.'),
  };
}
