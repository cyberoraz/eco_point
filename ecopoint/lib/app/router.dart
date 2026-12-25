import '../core/l10n/app_strings.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/qr/qr_payload.dart';
import '../domain/usecases/import_receipt_usecase.dart';
import '../presentation/ai_camera/ai_camera_screen.dart';
import '../presentation/dashboard/home_screen.dart';
import '../presentation/main_shell.dart';
import '../presentation/onboarding/onboarding_screen.dart';
import '../presentation/points/points_history_screen.dart';
import '../presentation/profile/achievements_screen.dart';
import '../presentation/profile/notifications_screen.dart';
import '../presentation/profile/profile_edit_screen.dart';
import '../presentation/profile/profile_screen.dart';
import '../presentation/profile/student_qr_fullscreen.dart';
import '../presentation/receipt/receipt_confirm_screen.dart';
import '../presentation/receipt/receipt_success_screen.dart';
import '../presentation/scanner/qr_scan_screen.dart';
import '../presentation/splash/splash_screen.dart';
import '../presentation/store/store_screen.dart';

/// EcoPoint gövda yönlendirmesi (go_router, StatefulShellRoute).
///
/// Alt navigasyon 4 dal içerir: Ana Sayfa, Puanlar, Mağaza, Profil.
/// 'QR Tara' ise merkezi aksiyon; tam ekran rota olarak açılır.
final GoRouter ecoPointRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (context, state) => SplashScreen()),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => OnboardingScreen(),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          MainShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/home', builder: (context, state) => HomeScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/points',
              builder: (context, state) => PointsHistoryScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/store', builder: (context, state) => StoreScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/profile',
              builder: (context, state) => ProfileScreen(),
            ),
          ],
        ),
      ],
    ),

    // Tam ekran rotalar ------------------------------------------------------
    GoRoute(path: '/scan', builder: (context, state) => QrScanScreen()),
    GoRoute(
      path: '/ai-camera',
      builder: (context, state) => const AiCameraScreen(),
    ),
    GoRoute(
      path: '/receipt-confirm',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>?;
        final payload = extra?['payload'];
        if (payload is! CollectionReceiptQrPayload) {
          return _InvalidArguments();
        }
        final alreadyProcessed = (extra!['alreadyProcessed'] as bool?) ?? false;
        return ReceiptConfirmScreen(
          data: ReceiptConfirmData(
            payload: payload,
            alreadyProcessed: alreadyProcessed,
          ),
        );
      },
    ),
    GoRoute(
      path: '/receipt-success',
      builder: (context, state) {
        final outcome = state.extra;
        if (outcome is! ImportReceiptOutcome || !outcome.success) {
          return _InvalidArguments();
        }
        return ReceiptSuccessScreen(outcome: outcome);
      },
    ),
    GoRoute(
      path: '/profile/student-qr',
      builder: (context, state) {
        final payload = state.extra;
        if (payload is! StudentQrPayload) {
          return _InvalidArguments();
        }
        return StudentQrFullscreenScreen(payload: payload);
      },
    ),
    GoRoute(
      path: '/profile/edit',
      builder: (context, state) => ProfileEditScreen(),
    ),
    GoRoute(
      path: '/profile/achievements',
      builder: (context, state) => AchievementsScreen(),
    ),
    GoRoute(
      path: '/notifications',
      builder: (context, state) => NotificationsScreen(),
    ),
  ],
);

class _InvalidArguments extends StatelessWidget {
  _InvalidArguments();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            tr(
              'Bu sayfa doğrudan açılırken gerekli veriler eksik. Lütfen ana ekrandan ilgili işlemi tekrar dene.',
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
