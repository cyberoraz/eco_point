import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_colors.dart';
import '../core/l10n/app_strings.dart';

/// 5 kanallı alt navigasyon kabuğu (beyaz zemin, seçili öğe mavi).
class MainShell extends StatelessWidget {
  MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0x14000000))),
          boxShadow: [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 14,
              offset: Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 68,
            child: Row(
              children: [
                _item(0, Icons.home_outlined, Icons.home_rounded, tr('Ana Sayfa')),
                _item(
                  1,
                  Icons.qr_code_scanner_rounded,
                  Icons.qr_code_scanner_rounded,
                  tr('Teslimat'),
                ),
                _item(2, Icons.history_rounded, Icons.history_rounded, tr('Geçmiş')),
                _item(3, Icons.insights_outlined, Icons.insights_rounded, tr('Raporlar')),
                _item(4, Icons.settings_outlined, Icons.settings_rounded, tr('Ayarlar')),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(
    int i,
    IconData icon,
    IconData selectedIcon,
    String label,
  ) {
    final selected = navigationShell.currentIndex == i;
    final color = selected ? AppColors.primaryDark : AppColors.textMuted;
    return Expanded(
      child: InkResponse(
        onTap: () => navigationShell.goBranch(
          i,
          initialLocation: i == navigationShell.currentIndex,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? selectedIcon : icon, size: 25, color: color),
            SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
