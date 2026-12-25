import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../collector/collector_cubit.dart';
import '../common/widgets.dart';
import '../../core/l10n/app_strings.dart';

class OnboardingScreen extends StatefulWidget {
  OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _pointCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _pointCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _pointCtrl.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_saving) {
      return;
    }
    final name = _nameCtrl.text.trim();
    final point = _pointCtrl.text.trim();
    if (name.length < 2 || point.isEmpty) {
      showEcoSnack(
        context,
        tr('İsim (en az 2 karakter) ve toplama noktası zorunludur.'),
        error: true,
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await context.read<CollectorCubit>().create(
        fullName: name,
        collectionPoint: point,
      );
      if (!mounted) {
        return;
      }
      context.go('/home');
    } on Object {
      if (mounted) {
        showEcoSnack(
          context,
          tr('Profil oluşturulamadı. Lütfen tekrar deneyin.'),
          error: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF7FDBFF), AppColors.background],
            stops: [0.0, 0.45],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '🚚',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 60),
                  ),
                  SizedBox(height: 12),
                  Text(
                    tr('Görevli profili oluştur'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textDark,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    tr('Bu bilgiler yalnızca cihazında saklanır ve teslimat kayıtlarında görevli kimliği olarak kullanılır.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 24),
                  EcoCard(
                    padding: EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _nameCtrl,
                          decoration: InputDecoration(
                            hintText: tr('Ad Soyad'),
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                          textInputAction: TextInputAction.next,
                        ),
                        SizedBox(height: 12),
                        TextField(
                          controller: _pointCtrl,
                          decoration: InputDecoration(
                            hintText: tr('Toplama noktası (örn. Okul Bahçesi)'),
                            prefixIcon: Icon(Icons.location_on_outlined),
                          ),
                        ),
                        SizedBox(height: 20),
                        FilledButton(
                          onPressed: _saving ? null : _create,
                          child: _saving
                              ? SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(tr('Başla')),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
