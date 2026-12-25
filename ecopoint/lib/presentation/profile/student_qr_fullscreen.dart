import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/qr/qr_codec.dart';
import '../../core/qr/qr_payload.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';

/// Öğrenci QR kodunun tam ekran görünümü — parlak ve taranabilir.
class StudentQrFullscreenScreen extends StatelessWidget {
  const StudentQrFullscreenScreen({super.key, required this.payload});

  final StudentQrPayload payload;

  @override
  Widget build(BuildContext context) {
    final qrSize = (MediaQuery.sizeOf(context).width - 140).clamp(180.0, 268.0);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text(tr('Öğrenci QR Kodum')),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.spaceXl,
              AppTokens.spaceLg,
              AppTokens.spaceXl,
              AppTokens.spaceXl,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(AppTokens.spaceLg),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppTokens.radiusXl),
                    border: Border.all(color: AppColors.border, width: 2),
                  ),
                  child: QrImageView(
                    data: QrCodec.encodeStudent(payload),
                    size: qrSize,
                    backgroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceXl),
                Text(
                  payload.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceXs),
                Text(
                  payload.className,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceSm),
                Text(
                  'ID: ${payload.studentId}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceXl),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.spaceLg,
                    vertical: AppTokens.spaceMd,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.heartGreen,
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  ),
                  child: Text(
                    tr(
                      'Ekrandaki kod parlak ve net olsun; görevli bu kodu taradığında teslimat başlatılabilir.',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      height: 1.35,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
