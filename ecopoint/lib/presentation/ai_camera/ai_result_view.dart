import 'package:flutter/material.dart';

import '../../core/ai/ai_vision_service.dart';
import '../../core/ai/waste_analysis.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../common/widgets.dart';
import 'ai_camera_cubit.dart';

/// Hata türüne göre kullanıcıya gösterilecek yerelleştirilmiş mesaj.
String aiFailureMessage(AiFailureKind? kind) => switch (kind) {
  AiFailureKind.missingKey => tr(
    'AI API anahtarı girilmemiş. Ayarlardan anahtarını ekleyip tekrar dene.',
  ),
  AiFailureKind.invalidKey => tr(
    'API anahtarı geçersiz görünüyor. Ayarlardan kontrol et.',
  ),
  AiFailureKind.quota => tr(
    'AI isteği sınırına ulaşıldı. Biraz sonra tekrar dene.',
  ),
  AiFailureKind.network => tr(
    'İnternet bağlantısı kurulamadı. Bağlantını kontrol edip tekrar dene.',
  ),
  AiFailureKind.badResponse => tr('AI yanıtı işlenemedi. Lütfen tekrar dene.'),
  AiFailureKind.server => tr(
    'AI sunucusuna ulaşılamadı. Biraz sonra tekrar dene.',
  ),
  _ => tr('AI analizi şu anda yapılamadı. Lütfen tekrar dene.'),
};

double _safeAspect(double value) =>
    value.isFinite && value > 0.3 && value < 3.0 ? value : 0.75;

/// Analiz sürerken çekilen fotoğrafın üzerinde yükleniyor katmanı gösterir.
class AiAnalyzingView extends StatelessWidget {
  const AiAnalyzingView({super.key, required this.state});

  final AiCameraState state;

  @override
  Widget build(BuildContext context) {
    final bytes = state.imageBytes;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.spaceLg,
        AppTokens.spaceSm,
        AppTokens.spaceLg,
        AppTokens.spaceXl,
      ),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppTokens.radiusXl),
          child: AspectRatio(
            aspectRatio: _safeAspect(state.imageAspectRatio),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (bytes != null)
                  Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true)
                else
                  const ColoredBox(color: AppColors.textDark),
                ColoredBox(color: AppColors.textDark.withValues(alpha: 0.6)),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 44,
                          height: 44,
                          child: CircularProgressIndicator(
                            strokeWidth: 4,
                            color: AppColors.accent,
                            backgroundColor: Colors.white24,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          tr('AI fotoğrafı inceliyor...'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          tr(
                            'Nesneler tanınıyor ve çevresel etkileri hesaplanıyor.',
                          ),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.84),
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Analiz sonucu (başarılı veya hatalı) ekranı.
///
/// Başarılı sonuçta: üzerinde tespit kutuları bulunan fotoğraf, seçili
/// nesnenin doğada yok olma süresi ve çevresel zararı, diğer nesneler ve
/// AI özeti gösterilir.
class AiResultView extends StatelessWidget {
  const AiResultView({
    super.key,
    required this.state,
    required this.onSelect,
    required this.onRetake,
    this.onRetry,
    this.onOpenSettings,
  });

  final AiCameraState state;
  final ValueChanged<int> onSelect;
  final VoidCallback onRetake;
  final VoidCallback? onRetry;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final failed = state.status == AiCameraStatus.failure;
    final analysis = state.analysis;
    final items = (!failed ? analysis?.items : null) ?? const <WasteItem>[];
    final selected = state.selectedItem;
    final hasBoxes = items.any((item) => item.box != null);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.spaceLg,
        AppTokens.spaceSm,
        AppTokens.spaceLg,
        AppTokens.spaceXl,
      ),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppTokens.radiusXl),
              child: ColoredBox(
                color: AppColors.textDark,
                child: AspectRatio(
                  aspectRatio: _safeAspect(state.imageAspectRatio),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          if (state.imageBytes != null)
                            Image.memory(
                              state.imageBytes!,
                              fit: BoxFit.contain,
                              gaplessPlayback: true,
                            ),
                          if (!failed)
                            ..._buildBoxes(
                              items,
                              state.selectedIndex,
                              constraints.maxWidth,
                              constraints.maxHeight,
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                if (!failed && hasBoxes) ...[
                  const Icon(
                    Icons.touch_app_rounded,
                    size: 17,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      tr('Bir nesneye dokunarak incele'),
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ] else
                  const Spacer(),
                if (!failed) const _AiBadge(),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (failed)
          ..._failureContent()
        else
          ..._successContent(analysis, items, selected),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Fotoğraf üzerindeki kutular
  // ---------------------------------------------------------------------------

  List<Widget> _buildBoxes(
    List<WasteItem> items,
    int selectedIndex,
    double width,
    double height,
  ) {
    final widgets = <Widget>[];

    // 1) Kutular (önce çizilir, etiketlerin altında kalır).
    for (var i = 0; i < items.length; i++) {
      final box = items[i].box;
      if (box == null) continue;
      final selected = i == (selectedIndex.clamp(0, items.length - 1));
      final color = selected ? AppColors.warning : AppColors.accent;
      widgets.add(
        Positioned(
          left: box.left * width,
          top: box.top * height,
          width: (box.right - box.left) * width,
          height: (box.bottom - box.top) * height,
          child: Semantics(
            button: true,
            selected: selected,
            label: items[i].name,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelect(i),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color.withValues(alpha: selected ? 0.2 : 0.06),
                  border: Border.all(color: color, width: selected ? 3 : 2.2),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ),
      );
    }

    // 2) Etiketler (kutunun hemen üstünde; üstte yer yoksa içinde).
    for (var i = 0; i < items.length; i++) {
      final box = items[i].box;
      if (box == null) continue;
      final selected = i == (selectedIndex.clamp(0, items.length - 1));
      final maxLabelWidth = (width * 0.6).clamp(90.0, 170.0);
      final labelLeft = (box.left * width).clamp(
        4.0,
        (width - maxLabelWidth - 4).clamp(4.0, double.infinity),
      );
      final boxTop = box.top * height;
      final labelTop = boxTop >= 28
          ? boxTop - 26
          : (boxTop + 4).clamp(0.0, (height - 26).clamp(0.0, double.infinity));

      widgets.add(
        Positioned(
          left: labelLeft,
          top: labelTop,
          child: GestureDetector(
            onTap: () => onSelect(i),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxLabelWidth),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.warning
                      : Colors.black.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.white.withValues(
                      alpha: selected ? 0.9 : 0.25,
                    ),
                  ),
                ),
                child: Text(
                  items[i].name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? AppColors.textDark : Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return widgets;
  }

  // ---------------------------------------------------------------------------
  // Başarılı sonuç
  // ---------------------------------------------------------------------------

  List<Widget> _successContent(
    WasteAnalysis? analysis,
    List<WasteItem> items,
    WasteItem? selected,
  ) {
    if (analysis == null) return const [];

    if (items.isEmpty || selected == null) {
      return [
        EcoCard(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: const BoxDecoration(
                  color: AppColors.warningContainer,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.search_off_rounded,
                  color: AppColors.onWarningContainer,
                  size: 34,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                tr(
                  'Bu fotoğrafta tanınabilir atık bulunamadı. Daha yakın ve net bir fotoğrafla tekrar dene.',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textDark,
                  fontWeight: FontWeight.w700,
                  fontSize: 14.5,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        if (analysis.summary.isNotEmpty) ...[
          const SizedBox(height: 12),
          _SummaryCard(summary: analysis.summary),
        ],
        const SizedBox(height: 16),
        _RetakeButton(onPressed: onRetake),
      ];
    }

    final selectedIndex = state.selectedIndex.clamp(0, items.length - 1);
    return [
      _SelectedItemCard(item: selected),
      if (items.length > 1) ...[
        const SizedBox(height: 6),
        SectionTitle(
          tr('Tespit edilen atıklar ({adet})', {'adet': '${items.length}'}),
        ),
        SizedBox(
          height: 70,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(bottom: 4),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) => _ObjectChip(
              index: index,
              item: items[index],
              selected: index == selectedIndex,
              onTap: () => onSelect(index),
            ),
          ),
        ),
      ],
      if (analysis.summary.isNotEmpty) ...[
        const SizedBox(height: 12),
        _SummaryCard(summary: analysis.summary),
      ],
      const SizedBox(height: 16),
      _RetakeButton(onPressed: onRetake),
    ];
  }

  // ---------------------------------------------------------------------------
  // Hatalı sonuç
  // ---------------------------------------------------------------------------

  List<Widget> _failureContent() {
    final kind = state.failureKind;
    final needsKey =
        kind == AiFailureKind.missingKey || kind == AiFailureKind.invalidKey;
    return [
      EcoCard(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: const BoxDecoration(
                color: AppColors.warningContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: AppColors.onWarningContainer,
                size: 32,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              tr('Analiz tamamlanamadı'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textDark,
                fontWeight: FontWeight.w900,
                fontSize: 17,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              aiFailureMessage(kind),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontWeight: FontWeight.w600,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      if (needsKey && onOpenSettings != null)
        FilledButton.icon(
          onPressed: onOpenSettings,
          icon: const Icon(Icons.key_rounded),
          label: Text(tr('API Anahtarı Ekle')),
        )
      else if (onRetry != null)
        FilledButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded),
          label: Text(tr('Tekrar Dene')),
        ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: onRetake,
        icon: const Icon(Icons.camera_alt_rounded),
        label: Text(tr('Yeni Fotoğraf Çek')),
      ),
      if (needsKey && onRetry != null) ...[
        const SizedBox(height: 4),
        TextButton(
          onPressed: onRetry,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primaryDark,
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          child: Text(tr('Tekrar Dene')),
        ),
      ],
    ];
  }
}

class _AiBadge extends StatelessWidget {
  const _AiBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.heartGreen,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.auto_awesome_rounded,
            size: 13,
            color: AppColors.primaryDark,
          ),
          const SizedBox(width: 4),
          Text(
            tr('AI tahmini'),
            style: const TextStyle(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w800,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _RetakeButton extends StatelessWidget {
  const _RetakeButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.camera_alt_rounded),
      label: Text(tr('Yeni Fotoğraf Çek')),
    );
  }
}

/// Seçili atık nesnesinin ayrıntı kartı: süre, zarar puanı, zarar ve öneri.
class _SelectedItemCard extends StatelessWidget {
  const _SelectedItemCard({required this.item});

  final WasteItem item;

  @override
  Widget build(BuildContext context) {
    final score = item.damageScore.clamp(1, 10);
    final scoreColor = score <= 3
        ? AppColors.primaryDark
        : (score <= 6 ? AppColors.warning : AppColors.error);

    return EcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  color: AppColors.heartGreen,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.recycling_rounded,
                  color: AppColors.primaryDark,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (item.material.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(bottom: 5),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          item.material,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    Text(
                      item.name,
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontWeight: FontWeight.w900,
                        fontSize: 19,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _MetricTile(
                    icon: Icons.hourglass_bottom_rounded,
                    iconBg: AppColors.infoContainer,
                    iconColor: AppColors.info,
                    label: tr('Doğada yok olma süresi'),
                    value: Formatters.decompositionTime(
                      item.decompositionYears,
                    ),
                    valueColor: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricTile(
                    icon: Icons.warning_amber_rounded,
                    iconBg: scoreColor.withValues(alpha: 0.14),
                    iconColor: scoreColor,
                    label: tr('Çevresel zarar'),
                    value: '$score/10',
                    valueColor: scoreColor,
                    progress: score / 10,
                    progressColor: scoreColor,
                  ),
                ),
              ],
            ),
          ),
          if (item.damage.isNotEmpty) ...[
            const SizedBox(height: 16),
            _SectionLabel(
              icon: Icons.report_problem_rounded,
              text: tr('Verdiği zarar'),
              color: AppColors.error,
            ),
            const SizedBox(height: 6),
            Text(
              item.damage,
              style: const TextStyle(
                color: AppColors.textDark,
                fontSize: 14.5,
                height: 1.45,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (item.advice.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.lightbulb_rounded,
                    color: AppColors.primaryDark,
                    size: 20,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('Ne yapmalı?'),
                          style: const TextStyle(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w900,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.advice,
                          style: const TextStyle(
                            color: AppColors.textDark,
                            fontSize: 13.5,
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.valueColor,
    this.progress,
    this.progressColor,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String value;
  final Color valueColor;
  final double? progress;
  final Color? progressColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 15, color: iconColor),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                color: valueColor,
                fontWeight: FontWeight.w900,
                fontSize: 21,
                height: 1.1,
              ),
            ),
          ),
          if (progress != null) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress!.clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: AppColors.border,
                color: progressColor ?? AppColors.accent,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({
    required this.icon,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 5),
        Text(
          text,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}

class _ObjectChip extends StatelessWidget {
  const _ObjectChip({
    required this.index,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final int index;
  final WasteItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? Colors.white : AppColors.textDark;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.white,
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.22)
                      : AppColors.heartGreen,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    color: selected ? Colors.white : AppColors.primaryDark,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 150),
                    child: Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: foreground,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Text(
                    Formatters.decompositionTime(item.decompositionYears),
                    style: TextStyle(
                      color: selected
                          ? Colors.white.withValues(alpha: 0.85)
                          : AppColors.textMuted,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary});

  final String summary;

  @override
  Widget build(BuildContext context) {
    return EcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.primaryDark,
                  borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: Colors.white,
                  size: 17,
                ),
              ),
              const SizedBox(width: 9),
              Text(
                tr('AI Özeti'),
                style: const TextStyle(
                  color: AppColors.textDark,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            summary,
            style: const TextStyle(
              color: AppColors.textDark,
              fontSize: 14.5,
              height: 1.45,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.info_outline_rounded,
                  size: 15,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  tr(
                    'AI sonuçları bilgilendirme amaçlı tahminlerdir; kesin ölçüm değildir.',
                  ),
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
