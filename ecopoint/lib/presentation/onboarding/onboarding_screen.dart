import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/di.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/avatars.dart';
import '../../data/models/student_profile.dart';
import '../../data/repositories/profile_repository.dart';

/// Öğrenci profili oluşturma/düzenleme (yerel kayıt; backend yok).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.existingProfile});

  /// verilirse ekran 'düzenleme' moduna geçer.
  final StudentProfile? existingProfile;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _schoolCtrl;
  late final TextEditingController _classCtrl;
  late final TextEditingController _numberCtrl;

  late String _avatar;
  bool _saving = false;

  bool get _isEditing => widget.existingProfile != null;

  @override
  void initState() {
    super.initState();
    final p = widget.existingProfile;
    _nameCtrl = TextEditingController(text: p?.fullName ?? '');
    _schoolCtrl = TextEditingController(text: p?.schoolName ?? '');
    _classCtrl = TextEditingController(text: p?.className ?? '');
    _numberCtrl = TextEditingController(text: p?.studentNumber ?? '');
    _avatar = p?.avatar ?? Avatars.list.first.path;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _schoolCtrl.dispose();
    _classCtrl.dispose();
    _numberCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _saving = true);
    try {
      final repo = sl<ProfileRepository>();
      if (_isEditing) {
        final p = widget.existingProfile!;
        p
          ..fullName = _nameCtrl.text.trim()
          ..schoolName = _schoolCtrl.text.trim()
          ..className = _classCtrl.text.trim()
          ..studentNumber = _numberCtrl.text.trim()
          ..avatar = _avatar;
        await repo.update(p);
        if (!mounted) {
          return;
        }
        context.pop();
      } else {
        await repo.create(
          fullName: _nameCtrl.text,
          schoolName: _schoolCtrl.text,
          className: _classCtrl.text,
          avatar: _avatar,
          studentNumber: _numberCtrl.text,
        );
        if (!mounted) {
          return;
        }
        context.go('/home');
      }
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Profil kaydedilemedi. Lütfen tekrar dene.')),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? tr('Profili Düzenle') : tr('Profilini Oluştur'),
        ),
        automaticallyImplyLeading: _isEditing,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.spaceLg,
              AppTokens.spaceSm,
              AppTokens.spaceLg,
              AppTokens.spaceXl,
            ),
            children: [
              Text(
                'EcoPoint',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(color: AppColors.primaryDark),
              ),
              const SizedBox(height: AppTokens.spaceXs),
              Text(
                tr(AppConstants.appDesc),
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: AppTokens.spaceXl),

              // Avatar seçimi
              Text(
                tr('Avatarını seç'),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: AppTokens.spaceMd),
              Wrap(
                spacing: AppTokens.spaceSm,
                runSpacing: AppTokens.spaceSm,
                children: [
                  for (final a in Avatars.list)
                    Semantics(
                      button: true,
                      selected: _avatar == a.path,
                      child: GestureDetector(
                        onTap: () => setState(() => _avatar = a.path),
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: _avatar == a.path
                                ? AppColors.heartGreen
                                : AppColors.surfaceMuted,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _avatar == a.path
                                  ? AppColors.primary
                                  : AppColors.border,
                              width: _avatar == a.path ? 2.5 : 1,
                            ),
                          ),
                          child: Image.asset(a.path, width: 50, height: 50),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceXl),

              _field(
                _nameCtrl,
                tr('Ad Soyad'),
                validator: (v) {
                  if (v == null || v.trim().length < 3) {
                    return tr('En az 3 karakter gir');
                  }
                  return null;
                },
              ),
              _field(
                _schoolCtrl,
                tr('Okul Adı'),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return tr('Okul adı gerekli');
                  }
                  return null;
                },
              ),
              _field(
                _classCtrl,
                tr('Sınıf (ör. 5-A)'),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return tr('Sınıf gerekli');
                  }
                  return null;
                },
              ),
              _field(
                _numberCtrl,
                tr('Öğrenci numarası (isteğe bağlı)'),
                keyboardType: TextInputType.text,
                requiredField: false,
              ),
              const SizedBox(height: AppTokens.spaceSm),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(_isEditing ? tr('Kaydet') : tr('Başlayalım!')),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              Text(
                tr('Profil yalnızca bu cihazda saklanır; internet gerekmez.'),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String label, {
    String? Function(String?)? validator,
    TextInputType keyboardType = TextInputType.text,
    bool requiredField = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.spaceMd),
      child: TextFormField(
        controller: ctrl,
        decoration: InputDecoration(labelText: label),
        keyboardType: keyboardType,
        validator: requiredField ? validator : null,
        textCapitalization: TextCapitalization.words,
      ),
    );
  }
}
