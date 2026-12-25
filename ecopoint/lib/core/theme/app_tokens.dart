import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Tasarım sistemi ölçüleri: 4/8 tabanlı boşluk, yarıçap ve dokunma hedefleri.
abstract final class AppTokens {
  // Boşluk ölçeği (4/8 katları).
  static const double spaceXs = 4;
  static const double spaceSm = 8;
  static const double spaceMd = 12;
  static const double spaceLg = 16;
  static const double spaceXl = 24;
  static const double spaceXxl = 32;

  static const double space2Xs = 2;
  static const double space2Xl = 48;

  // Köşe yarıçapları.
  static const double radiusSm = 10;
  static const double radiusMd = 14;
  static const double radiusLg = 16;
  static const double radiusXl = 20;
  static const double radiusPill = 999;

  // Dokunma hedefi ve kontroller.
  static const double minTouch = 48;
  static const double controlHeight = 52;
  static const double compactControlHeight = 40;

  // Kenarlık.
  static const double borderWidth = 1;
}

/// Tema üzerinden erişilebilen tasarım ölçüleri.
@immutable
class EcoTokens extends ThemeExtension<EcoTokens> {
  const EcoTokens({
    this.spaceXs = AppTokens.spaceXs,
    this.spaceSm = AppTokens.spaceSm,
    this.spaceMd = AppTokens.spaceMd,
    this.spaceLg = AppTokens.spaceLg,
    this.spaceXl = AppTokens.spaceXl,
    this.spaceXxl = AppTokens.spaceXxl,
    this.radiusSm = AppTokens.radiusSm,
    this.radiusMd = AppTokens.radiusMd,
    this.radiusLg = AppTokens.radiusLg,
    this.radiusXl = AppTokens.radiusXl,
    this.borderColor = AppColors.border,
    this.dividerColor = AppColors.divider,
  });

  static const EcoTokens light = EcoTokens();

  final double spaceXs;
  final double spaceSm;
  final double spaceMd;
  final double spaceLg;
  final double spaceXl;
  final double spaceXxl;
  final double radiusSm;
  final double radiusMd;
  final double radiusLg;
  final double radiusXl;
  final Color borderColor;
  final Color dividerColor;

  static EcoTokens of(BuildContext context) =>
      Theme.of(context).extension<EcoTokens>() ?? light;

  @override
  EcoTokens copyWith({
    double? spaceXs,
    double? spaceSm,
    double? spaceMd,
    double? spaceLg,
    double? spaceXl,
    double? spaceXxl,
    double? radiusSm,
    double? radiusMd,
    double? radiusLg,
    double? radiusXl,
    Color? borderColor,
    Color? dividerColor,
  }) {
    return EcoTokens(
      spaceXs: spaceXs ?? this.spaceXs,
      spaceSm: spaceSm ?? this.spaceSm,
      spaceMd: spaceMd ?? this.spaceMd,
      spaceLg: spaceLg ?? this.spaceLg,
      spaceXl: spaceXl ?? this.spaceXl,
      spaceXxl: spaceXxl ?? this.spaceXxl,
      radiusSm: radiusSm ?? this.radiusSm,
      radiusMd: radiusMd ?? this.radiusMd,
      radiusLg: radiusLg ?? this.radiusLg,
      radiusXl: radiusXl ?? this.radiusXl,
      borderColor: borderColor ?? this.borderColor,
      dividerColor: dividerColor ?? this.dividerColor,
    );
  }

  @override
  EcoTokens lerp(EcoTokens? other, double t) {
    if (other == null) return this;
    return EcoTokens(
      spaceXs: lerpDouble(spaceXs, other.spaceXs, t),
      spaceSm: lerpDouble(spaceSm, other.spaceSm, t),
      spaceMd: lerpDouble(spaceMd, other.spaceMd, t),
      spaceLg: lerpDouble(spaceLg, other.spaceLg, t),
      spaceXl: lerpDouble(spaceXl, other.spaceXl, t),
      spaceXxl: lerpDouble(spaceXxl, other.spaceXxl, t),
      radiusSm: lerpDouble(radiusSm, other.radiusSm, t),
      radiusMd: lerpDouble(radiusMd, other.radiusMd, t),
      radiusLg: lerpDouble(radiusLg, other.radiusLg, t),
      radiusXl: lerpDouble(radiusXl, other.radiusXl, t),
      borderColor: Color.lerp(borderColor, other.borderColor, t)!,
      dividerColor: Color.lerp(dividerColor, other.dividerColor, t)!,
    );
  }

  static double lerpDouble(double a, double b, double t) => a + (b - a) * t;
}
