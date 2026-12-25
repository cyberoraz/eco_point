import 'package:flutter/material.dart';

import '../../core/di.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/models/student_profile.dart';
import '../../data/repositories/profile_repository.dart';
import '../onboarding/onboarding_screen.dart';

/// Profili düzenleme: aktif profili bir kez yükleyip onboarding formunu açar.
class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  late Future<StudentProfile?> _future;

  @override
  void initState() {
    super.initState();
    _future = sl<ProfileRepository>().getActive();
  }

  void _reload() {
    setState(() {
      _future = sl<ProfileRepository>().getActive();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<StudentProfile?>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final profile = snapshot.data;
        if (snapshot.hasError || profile == null) {
          return Scaffold(
            appBar: AppBar(title: Text(tr('Profili Düzenle'))),
            body: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppTokens.spaceXl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(AppTokens.radiusXl),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Icon(
                        Icons.person_off_rounded,
                        size: 34,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceLg),
                    Text(
                      tr('Profil bulunamadı'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    Text(
                      tr('Önce bir öğrenci profili oluşturmalısın.'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceXl),
                    FilledButton(
                      onPressed: _reload,
                      child: Text(tr('Tekrar Dene')),
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    TextButton(
                      onPressed: () {
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        }
                      },
                      child: Text(tr('Geri Dön')),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return OnboardingScreen(existingProfile: profile);
      },
    );
  }
}
