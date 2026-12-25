import 'package:flutter/material.dart';

/// EcoPoint renk paleti.
///
/// Ana kimlik: doğa temalı yeşil. Nötr yüzeyler ve semantik renkler
/// içerik kartlarını birbirinden ayırmak için ölçülü kullanılır.
abstract final class AppColors {
  static const Color primary = Color(0xFF0E9F6E);
  static const Color primaryDark = Color(0xFF0B8A5F);
  static const Color accent = Color(0xFF22C55E);
  static const Color tealAccent = Color(0xFF38B2F6);
  static const Color background = Color(0xFFF3FAF7);
  static const Color card = Color(0xFFFFFFFF);
  static const Color textDark = Color(0xFF14332B);
  static const Color textMuted = Color(0xFF6B8C82);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFDC2626);
  static const Color heartGreen = Color(0xFFDCFCE7);

  // Nötr yüzeyler ve çizgiler.
  static const Color border = Color(0xFFDCEBE4);
  static const Color divider = Color(0xFFE6F1EC);
  static const Color surfaceMuted = Color(0xFFF6FAF8);

  // Semantik yüzeyler.
  static const Color warningContainer = Color(0xFFFFF4D6);
  static const Color onWarningContainer = Color(0xFF7C4308);
  static const Color errorContainer = Color(0xFFFEE2E2);
  static const Color onErrorContainer = Color(0xFF991B1B);
  static const Color infoContainer = Color(0xFFE0F2FE);
  static const Color info = Color(0xFF0369A1);
}
