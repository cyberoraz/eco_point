import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_colors.dart';

/// EcoPoint alt navigasyonu:
/// Ana Sayfa · Puanlar · **QR Tara** (ortada belirgin) · Mağaza · Profil
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static final _branches = <String, int>{
    '/home': 0,
    '/points': 1,
    '/store': 2,
    '/profile': 3,
  };

  @override
  Widget build(BuildContext context) {
    final index = navigationShell.currentIndex;
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                _item(
                  context,
                  Icons.home_rounded,
                  tr('Ana Sayfa'),
                  '/home',
                  selected: index == 0,
                ),
                _item(
                  context,
                  Icons.stars_rounded,
                  tr('Puanlar'),
                  '/points',
                  selected: index == 1,
                ),
                Expanded(flex: 2, child: _scanButton(context)),
                _item(
                  context,
                  Icons.storefront_rounded,
                  tr('Mağaza'),
                  '/store',
                  selected: index == 2,
                ),
                _item(
                  context,
                  Icons.person_rounded,
                  tr('Profil'),
                  '/profile',
                  selected: index == 3,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(
    BuildContext context,
    IconData icon,
    String label,
    String route, {
    required bool selected,
  }) {
    final color = selected ? AppColors.primaryDark : AppColors.textMuted;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkResponse(
          onTap: () {
            final branch = _branches[route];
            if (branch != null) {
              navigationShell.goBranch(
                branch,
                initialLocation: branch == navigationShell.currentIndex,
              );
            }
          },
          radius: 32,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 24, color: color),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _scanButton(BuildContext context) {
    return Center(
      child: Semantics(
        button: true,
        label: tr('QR Tara'),
        child: Tooltip(
          message: tr('QR Tara'),
          child: InkResponse(
            onTap: () => context.push('/scan'),
            radius: 34,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.qr_code_scanner_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tr('QR Tara'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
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
