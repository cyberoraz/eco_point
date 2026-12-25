import 'package:flutter/material.dart' hide MaterialType;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/qr/material_type.dart';
import '../../core/theme/app_colors.dart';
import '../collector/collector_cubit.dart';
import '../common/widgets.dart';
import 'settings_cubit.dart';
import '../../core/l10n/app_strings.dart';

/// Ayarlar: profil, puan oranları, tema ve yedek.
class SettingsScreen extends StatelessWidget {
  SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Ayarlar'))),
      body: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, settings) {
          return BlocBuilder<CollectorCubit, CollectorCubitState>(
            builder: (context, collector) {
              return ListView(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  // Profil kartı.
                  EcoCard(
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: Color(0xFFDFF3FE),
                          child: Icon(
                            Icons.badge,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                collector.profile?.fullName ?? '—',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                  color: AppColors.textDark,
                                ),
                              ),
                              Text(
                                collector.profile?.collectionPoint ?? '',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.edit_outlined),
                          onPressed: () => _editProfile(context),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 16),

                  // Tema seçimi.
                  SectionTitle(title: tr('Tema')),
                  SizedBox(height: 8),
                  EcoCard(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Column(
                      children: [
                        _themeTile(
                          context,
                          icon: Icons.wb_sunny_outlined,
                          label: tr('Açık'),
                          selected: settings.themeMode == ThemeMode.light,
                          onTap: () => context
                              .read<SettingsCubit>()
                              .setThemeMode(ThemeMode.light),
                        ),
                        _themeTile(
                          context,
                          icon: Icons.nightlight_outlined,
                          label: tr('Sistem'),
                          selected: settings.themeMode == ThemeMode.system,
                          onTap: () => context
                              .read<SettingsCubit>()
                              .setThemeMode(ThemeMode.system),
                        ),
                        _themeTile(
                          context,
                          icon: Icons.dark_mode_outlined,
                          label: tr('Koyu'),
                          selected: settings.themeMode == ThemeMode.dark,
                          onTap: () => context
                              .read<SettingsCubit>()
                              .setThemeMode(ThemeMode.dark),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 16),

                  // Puan oranları.
                  SectionTitle(title: tr('Puan oranları (puan/kg)')),
                  SizedBox(height: 8),
                  EcoCard(
                    padding: EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      children: [
                        for (final entry in settings.rates)
                          _RateRow(
                            key: ValueKey(entry.key.id),
                            type: entry.key,
                            pointsPerKg: entry.value.pointsPerKg,
                            isActive: entry.value.isActive,
                          ),
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () =>
                                  context.read<SettingsCubit>().resetRates(),
                              child: Text(tr('Varsayılanlara dön')),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 16),

                  // Yedek.
                  SectionTitle(title: tr('Yedek ve taşıma')),
                  SizedBox(height: 8),
                  EcoCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FilledButton.icon(
                          onPressed: () => _export(context),
                          icon: Icon(Icons.file_upload_outlined),
                          label: Text(tr('JSON yedek dışa aktar')),
                        ),
                        SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: () => _import(context),
                          icon: Icon(Icons.file_download_outlined),
                          label: Text(tr('JSON yedek içe aktar (birleştir)')),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 16),

                  // Sıfırlama.
                  EcoCard(
                    child: SizedBox(
                      width: double.infinity,
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.error,
                        ),
                        icon: Icon(Icons.delete_forever),
                        label: Text(tr('Tüm verileri sıfırla')),
                        onPressed: () => _reset(context),
                      ),
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    tr(
                    'EcoCollect çevrimdışı çalışır; tüm veriler yalnızca bu cihazda saklanır.',
                  ),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _themeTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: selected ? AppColors.primary : AppColors.textMuted,
      ),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          color: selected ? AppColors.primaryDark : AppColors.textDark,
        ),
      ),
      trailing: selected
          ? Icon(Icons.check_circle, color: AppColors.primary)
          : null,
      onTap: onTap,
    );
  }

  Future<void> _editProfile(BuildContext context) async {
    final cubit = context.read<CollectorCubit>();
    final profile = cubit.state.profile;
    if (profile == null) {
      return;
    }
    final nameCtrl = TextEditingController(text: profile.fullName);
    final pointCtrl = TextEditingController(text: profile.collectionPoint);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('Profil bilgileri')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(hintText: tr('Ad Soyad')),
            ),
            SizedBox(height: 10),
            TextField(
              controller: pointCtrl,
              decoration: InputDecoration(hintText: tr('Toplama noktası')),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr('Vazgeç')),
          ),
          FilledButton(
            onPressed: () async {
              await cubit.update(
                fullName: nameCtrl.text,
                collectionPoint: pointCtrl.text,
              );
              if (dialogContext.mounted) {
                Navigator.pop(dialogContext);
              }
            },
            child: Text(tr('Kaydet')),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    pointCtrl.dispose();
  }

  Future<void> _export(BuildContext context) async {
    final path = await context.read<SettingsCubit>().exportBackup();
    if (!context.mounted || path == null) {
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('Yedek kaydedildi')),
        content: Text(
          tr('Yedek dosyası cihazda kaydedildi: {dosya yolu}', {
            'dosya yolu': path,
          }),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr('Tamam')),
          ),
        ],
      ),
    );
  }

  Future<void> _import(BuildContext context) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('JSON yedeği yapıştır')),
        content: TextField(
          controller: controller,
          maxLines: 8,
          decoration: InputDecoration(
            hintText: tr('Yedek JSON içeriğini buraya yapıştırın…'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr('Vazgeç')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: Text(tr('İçe Aktar')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null || result.trim().isEmpty || !context.mounted) {
      return;
    }
    final cubit = context.read<SettingsCubit>();
    try {
      final imported = await cubit.importBackup(result);
      if (context.mounted) {
        showEcoSnack(
          context,
          imported != null
              ? tr('{sayı} kayıt içe aktarıldı.', {'sayı': '$imported'})
              : tr('İçe aktarım tamamlanamadı.'),
          error: imported == null,
        );
      }
    } on FormatException {
      if (context.mounted) {
        showEcoSnack(
          context,
          tr('Bozuk veya geçersiz yedek dosyası.'),
          error: true,
        );
      }
    } catch (_) {
      if (context.mounted) {
        showEcoSnack(
          context,
          tr('İçe aktarım tamamlanamadı.'),
          error: true,
        );
      }
    }
  }

  Future<void> _reset(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('Tüm veriler silinecek')),
        content: Text(
          tr(
            'Teslimat kayıtları, puan oranları ve aktif profil kalıcı olarak silinir. Bu işlem geri alınamaz. Devam edilsin mi?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(tr('Vazgeç')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(tr('Evet, sıfırla')),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      final collectorCubit = context.read<CollectorCubit>();
      await context.read<SettingsCubit>().resetAllData();
      await collectorCubit.load();
      if (context.mounted) {
        showEcoSnack(context, tr('Tüm veriler sıfırlandı.'));
        // Profil silindi → onboarding akışına dön.
        context.go('/onboarding');
      }
    }
  }
}

/// Tek bir puan oranı satırı: controller'ı kendi yaşam döngüsünde tutar,
/// böylece kabuk her yeniden çizildiğinde yazılan değer kaybolmaz.
class _RateRow extends StatefulWidget {
  _RateRow({
    super.key,
    required this.type,
    required this.pointsPerKg,
    required this.isActive,
  });

  final MaterialType type;
  final double pointsPerKg;
  final bool isActive;

  @override
  State<_RateRow> createState() => _RateRowState();
}

class _RateRowState extends State<_RateRow> {
  late final TextEditingController _controller;
  late final FocusNode _focus;
  bool _saving = false;

  static String _format(double value) => value == value.roundToDouble()
      ? value.round().toString()
      : value.toString();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _format(widget.pointsPerKg));
    _focus = FocusNode();
  }

  @override
  void didUpdateWidget(covariant _RateRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pointsPerKg != widget.pointsPerKg && !_focus.hasFocus) {
      final next = _format(widget.pointsPerKg);
      if (_controller.text != next) {
        _controller.text = next;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _save(String raw) async {
    if (_saving) {
      return;
    }
    final value = double.tryParse(raw.trim().replaceAll(',', '.'));
    if (value == null ||
        !value.isFinite ||
        value <= 0 ||
        value > 100000) {
      showEcoSnack(context, tr('Geçersiz oran.'), error: true);
      return;
    }
    setState(() => _saving = true);
    final ok = await context.read<SettingsCubit>().updateRate(
      widget.type,
      value,
    );
    if (!mounted) {
      return;
    }
    setState(() => _saving = false);
    if (ok) {
      showEcoSnack(
        context,
        tr('{atık türü} oranı güncellendi. Eski teslimatlar etkilenmez.', {
          'atık türü': widget.type.label,
        }),
      );
    } else {
      showEcoSnack(context, tr('Oran güncellenemedi.'), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = widget.type;
    final isActive = widget.isActive;
    return ListTile(
      contentPadding: EdgeInsets.symmetric(horizontal: 12),
      leading: Image.asset(
        type.emojiAsset,
        width: 26,
        height: 26,
        errorBuilder: (_, _, _) => Icon(Icons.recycling, size: 22),
      ),
      title: Text(
        type.label,
        style: TextStyle(
          color: isActive ? AppColors.textDark : AppColors.textMuted,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: isActive
          ? null
          : Text(
              tr('Devre dışı'),
              style: TextStyle(fontSize: 11, color: AppColors.warning),
            ),
      trailing: SizedBox(
        width: 150,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                focusNode: _focus,
                enabled: !_saving,
                textAlign: TextAlign.right,
                keyboardType: TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                ),
                onSubmitted: _save,
              ),
            ),
            Switch(
              value: isActive,
              onChanged: (_) =>
                  context.read<SettingsCubit>().toggleRateActive(type),
            ),
          ],
        ),
      ),
    );
  }
}
