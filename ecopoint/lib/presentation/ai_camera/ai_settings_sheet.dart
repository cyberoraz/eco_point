import 'package:flutter/material.dart';

import '../../core/ai/ai_settings_store.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';

/// AI sağlayıcısı ve API anahtarını düzenlemek için alt sayfayı açar.
/// Kaydedilirse `true` döner.
Future<bool?> showAiSettingsSheet(
  BuildContext context, {
  required AiSettingsStore store,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => AiSettingsSheet(store: store),
  );
}

/// AI Ayarları alt sayfası: sağlayıcı seçimi + API anahtarı alanı.
class AiSettingsSheet extends StatefulWidget {
  const AiSettingsSheet({super.key, required this.store});

  final AiSettingsStore store;

  @override
  State<AiSettingsSheet> createState() => _AiSettingsSheetState();
}

class _AiSettingsSheetState extends State<AiSettingsSheet> {
  late AiProvider _provider;
  late final TextEditingController _keyController;
  bool _obscure = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _provider = widget.store.settings.provider;
    _keyController = TextEditingController(
      text: widget.store.settings.apiKeyFor(_provider),
    );
  }

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  void _selectProvider(AiProvider provider) {
    if (provider == _provider || _saving) return;
    setState(() {
      _provider = provider;
      _keyController.text = widget.store.settings.apiKeyFor(provider);
      _error = null;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final key = _keyController.text.trim();
    if (key.isEmpty) {
      setState(() => _error = tr('API anahtarı boş olamaz.'));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.store.save(provider: _provider, apiKey: key);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = tr('Anahtar kaydedilemedi. Lütfen tekrar dene.');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTokens.radiusXl),
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppTokens.spaceXl,
            10,
            AppTokens.spaceXl,
            AppTokens.spaceLg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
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
                      Icons.key_rounded,
                      color: AppColors.primaryDark,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: AppTokens.spaceMd),
                  Expanded(
                    child: Text(
                      tr('AI Ayarları'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: tr('Kapat'),
                    onPressed: _saving
                        ? null
                        : () => Navigator.of(context).pop(false),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceMd),
              _FieldLabel(tr('Sağlayıcı')),
              const SizedBox(height: AppTokens.spaceSm),
              Row(
                children: [
                  for (var i = 0; i < AiProvider.values.length; i++) ...[
                    if (i > 0) const SizedBox(width: AppTokens.spaceSm),
                    Expanded(
                      child: _ProviderOption(
                        provider: AiProvider.values[i],
                        selected: AiProvider.values[i] == _provider,
                        onTap: () => _selectProvider(AiProvider.values[i]),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppTokens.spaceSm),
              Text(
                tr(
                  "Gemini'da ücretsiz kullanım kotası bulunur; OpenAI ücretlidir.",
                ),
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),
              _FieldLabel(tr('API Anahtarı')),
              const SizedBox(height: AppTokens.spaceSm),
              TextField(
                controller: _keyController,
                obscureText: _obscure,
                autocorrect: false,
                enableSuggestions: false,
                keyboardType: TextInputType.visiblePassword,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _save(),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                decoration: InputDecoration(
                  hintText: tr('API anahtarını buraya yapıştır'),
                  prefixIcon: const Icon(
                    Icons.vpn_key_rounded,
                    color: AppColors.textMuted,
                  ),
                  suffixIcon: IconButton(
                    tooltip: _obscure
                        ? tr('Anahtarı göster')
                        : tr('Anahtarı gizle'),
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_rounded
                          : Icons.visibility_off_rounded,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppTokens.spaceSm),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      color: AppColors.error,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              const SizedBox(height: AppTokens.spaceSm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.lock_outline_rounded,
                      size: 15,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      tr('Anahtar yalnızca bu cihazda saklanır.'),
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceLg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textMuted,
                      ),
                      child: Text(tr('Vazgeç')),
                    ),
                  ),
                  const SizedBox(width: AppTokens.spaceSm),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : Text(tr('Kaydet')),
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

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: Theme.of(context).textTheme.titleSmall);
  }
}

class _ProviderOption extends StatelessWidget {
  const _ProviderOption({
    required this.provider,
    required this.selected,
    required this.onTap,
  });

  final AiProvider provider;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          constraints: const BoxConstraints(minHeight: AppTokens.minTouch),
          padding: const EdgeInsets.symmetric(
            vertical: AppTokens.spaceMd,
            horizontal: AppTokens.spaceSm,
          ),
          decoration: BoxDecoration(
            color: selected ? AppColors.heartGreen : Colors.white,
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? AppColors.primary : AppColors.textMuted,
                size: 20,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  provider.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected
                        ? AppColors.primaryDark
                        : AppColors.textDark,
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
