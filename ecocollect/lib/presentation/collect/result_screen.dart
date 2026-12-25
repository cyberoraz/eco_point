import 'package:flutter/material.dart' hide MaterialType;
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/qr/qr_codec.dart';
import '../../core/qr/qr_payload.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../common/widgets.dart';
import '../../core/l10n/app_strings.dart';

/// Makbuz QR ekranı — kayıt zaten Hive'a yazılmıştır; öğrenci bu QR'ı
/// EcoPoint uygulamasıyla okutup puanları hesabına ekler.
class ResultScreen extends StatelessWidget {
  ResultScreen({super.key, required this.receipt});

  final CollectionReceiptQrPayload receipt;

  @override
  Widget build(BuildContext context) {
    final payload = QrCodec.encodeCollectionReceipt(receipt);
    final materialLine =
        '${receipt.materialType.label} · ${Formatters.weight(receipt.weightGrams)}';
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Icon(Icons.check_circle_rounded, color: AppColors.accent, size: 24),
            SizedBox(width: 8),
            Text(tr('Teslimat Tamamlandı')),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 460),
              child: Column(
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.accent,
                      size: 60,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    tr('Teslimat Başarılı!'),
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 24,
                      color: AppColors.textDark,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    materialLine,
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 16),
                  EcoCard(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Container(
                          padding: EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: Color(0xFFE2EEF6)),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: QrImageView(
                            data: payload,
                            version: QrVersions.auto,
                            size: 210,
                            backgroundColor: Colors.white,
                          ),
                        ),
                        SizedBox(height: 10),
                        Text(
                          tr(
                            'Öğrenci EcoPoint uygulamasında "QR ile Puan Al" butonundan bu kodu okutmalı.',
                          ),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 12),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: Color(0xFFEAF6FF),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Color(0xFFCDEBFF)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            materialLine,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.star_rounded,
                          color: Color(0xFFF59E0B),
                          size: 22,
                        ),
                        SizedBox(width: 4),
                        Text(
                          '${Formatters.point(receipt.points)} puan',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 12),
                  EcoCard(
                    padding: EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Text(
                              tr('İşlem No'),
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                receipt.transactionId,
                                textAlign: TextAlign.right,
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: tr('İşlem numarasını kopyala'),
                              visualDensity: VisualDensity.compact,
                              icon: Icon(Icons.copy_rounded, size: 17),
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(text: receipt.transactionId),
                                );
                                showEcoSnack(
                                  context,
                                  tr('İşlem numarası kopyalandı'),
                                );
                              },
                            ),
                          ],
                        ),
                        Divider(height: 8),
                        Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              Text(
                                tr('Tarih'),
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              Spacer(),
                              Text(
                                Formatters.dateTime(
                                  receipt.createdAt.toLocal(),
                                ),
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: GradientActionButton(
                      label: tr('Yeni Teslimat'),
                      icon: Icons.refresh_rounded,
                      onPressed: () => context.go('/collect'),
                    ),
                  ),
                  SizedBox(height: 4),
                  TextButton(
                    onPressed: () => context.go('/home'),
                    child: Text(tr('Ana Sayfaya Dön')),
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
