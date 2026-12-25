import '../core/l10n/app_strings.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter/material.dart';

import '../core/di.dart';
import '../core/qr/qr_payload.dart';
import '../data/repositories/collector_profile_repository.dart';
import '../presentation/collect/result_screen.dart';
import '../presentation/collect/weighing_screen.dart';
import '../presentation/history/history_screen.dart';
import '../presentation/home/home_screen.dart';
import '../presentation/main_shell.dart';
import '../presentation/onboarding/onboarding_screen.dart';
import '../presentation/reports/reports_screen.dart';
import '../presentation/scanner/student_scan_screen.dart';
import '../presentation/settings/settings_screen.dart';
import '../presentation/splash/splash_screen.dart';

final router = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => SplashScreen(),
    ),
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
            GoRoute(
              path: '/home',
              builder: (context, state) => HomeScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/collect',
              builder: (context, state) => StudentScanScreen(),
            ),
            GoRoute(
              path: '/collect/weigh',
              builder: (context, state) {
                final payload = state.extra;
                if (payload is! StudentQrPayload) {
                  return _InvalidArguments();
                }
                return WeighingScreen(student: payload);
              },
            ),
            GoRoute(
              path: '/collect/result',
              builder: (context, state) {
                final payload = state.extra;
                if (payload is! CollectionReceiptQrPayload) {
                  return _InvalidArguments();
                }
                return ResultScreen(receipt: payload);
              },
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/history',
              builder: (context, state) => HistoryScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/reports',
              builder: (context, state) => ReportsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/profile',
              builder: (context, state) => SettingsScreen(),
            ),
          ],
        ),
      ],
      redirect: (context, state) async {
        // Görevli profili yoksa onboarding'e yönlendir (teslimat sekmesi
        // dahil tüm kabuk sayfaları için).
        final hasProfile =
            await sl<CollectorProfileRepository>().hasAnyProfile();
        final location = state.matchedLocation;
        final isShellRoute = [
          '/home',
          '/collect',
          '/history',
          '/reports',
          '/profile',
        ].any((prefix) => location == prefix || location.startsWith('$prefix/'));
        if (!hasProfile && isShellRoute) {
          return '/onboarding';
        }
        return null;
      },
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
            tr('Bu sayfa doğrudan açılırken gerekli veriler eksik. Lütfen ana ekrandan ilgili işlemi tekrar dene.'),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
