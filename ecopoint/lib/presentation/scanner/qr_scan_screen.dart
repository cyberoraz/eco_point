import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../common/widgets.dart';
import 'receipt_scanner_bloc.dart';

/// EcoPoint QR tarama ekranı — yalnızca `collection_receipt` kabul edilir.
class QrScanScreen extends StatelessWidget {
  const QrScanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ReceiptScannerBloc(),
      child: const _ScanView(),
    );
  }
}

class _ScanView extends StatefulWidget {
  const _ScanView();

  @override
  State<_ScanView> createState() => _ScanViewState();
}

class _ScanViewState extends State<_ScanView> {
  final MobileScannerController _controller = MobileScannerController(
    autoStart: true,
    detectionSpeed: DetectionSpeed.normal,
  );

  bool _isScanning = true;

  @override
  void dispose() {
    _controller.stop();
    _controller.dispose();
    super.dispose();
  }

  void _pause() {
    if (_isScanning) {
      _isScanning = false;
      _controller.stop();
    }
  }

  void _resume() {
    _isScanning = true;
    _controller.start();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (!_isScanning) {
      return;
    }
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw == null || raw.isEmpty) {
        continue;
      }
      _pause();
      if (!mounted) {
        return;
      }
      context.read<ReceiptScannerBloc>().add(ReceiptQrRawScanned(raw));
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    // State değişince BlocConsumer listener navigasyonu yönetir.
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          tr('Teslimat Makbuzunu Tara'),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            tooltip: tr('Feneri aç/kapat'),
            onPressed: _controller.toggleTorch,
            icon: const Icon(Icons.flashlight_on_rounded, color: Colors.white),
          ),
        ],
      ),
      body: BlocConsumer<ReceiptScannerBloc, ReceiptScannerState>(
        listener: (context, state) async {
          if (state is ReceiptScannedValid) {
            final bloc = context.read<ReceiptScannerBloc>();
            // Onay ekranından dönüldüğünde state 'valid' kalırsa kamera
            // kapalı kalır ve "Yeniden Tara" görünmez; bu yüzden dönüşte
            // taramayı sıfırlayıp kamerayı yeniden başlatıyoruz.
            await context.push(
              '/receipt-confirm',
              extra: {
                'payload': state.payload,
                'alreadyProcessed': state.alreadyProcessed,
              },
            );
            if (!mounted) {
              return;
            }
            bloc.add(ReceiptScannerReset());
            _resume();
          } else if (state is ReceiptScanFailed) {
            await showDialog<void>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                icon: Icon(
                  state.unsupported ? Icons.info_rounded : Icons.error_rounded,
                  color: AppColors.warning,
                  size: 36,
                ),
                title: Text(tr('QR Okunamadı')),
                content: Text(state.message),
                actions: [
                  FilledButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: Text(tr('Tamam')),
                  ),
                ],
              ),
            );
            if (context.mounted) {
              context.read<ReceiptScannerBloc>().add(ReceiptScannerReset());
              _resume();
            }
          }
        },
        bloc: context.read<ReceiptScannerBloc>(),
        builder: (context, state) {
          return Stack(
            children: [
              MobileScanner(
                controller: _controller,
                onDetect: _onDetect,
                errorBuilder: (context, error) {
                  return _cameraError(context, error);
                },
              ),
              // Tarama alanı çerçevesi
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 260,
                      height: 260,
                      child: CustomPaint(painter: _ScanFramePainter()),
                    ),
                    const SizedBox(height: AppTokens.spaceLg),
                    Container(
                      constraints: const BoxConstraints(maxWidth: 300),
                      margin: const EdgeInsets.symmetric(
                        horizontal: AppTokens.spaceXl,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.spaceLg,
                        vertical: AppTokens.spaceMd,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      ),
                      child: Text(
                        tr(
                          'Görevlinin gösterdiği teslimat QR kodunu bu alana okut',
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          height: 1.35,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    if (state is! ReceiptScannedValid)
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          context.read<ReceiptScannerBloc>().add(
                            ReceiptScannerReset(),
                          );
                          _resume();
                        },
                        child: Text(tr('Yeniden Tara')),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _cameraError(BuildContext context, Object error) {
    final theme = Theme.of(context);
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTokens.spaceXl),
          child: EcoCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.heartGreen,
                    borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                  ),
                  child: const Icon(
                    Icons.camera_alt_rounded,
                    color: AppColors.primaryDark,
                    size: 32,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceMd),
                DefaultTextStyle(
                  style: theme.textTheme.bodyMedium ?? const TextStyle(),
                  child: Column(
                    children: [
                      Text(
                        tr('Kameraya erişilemiyor'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        tr(
                          'Kamera izni gerekli. Ayarlardan kamera iznini etkinleştirip tekrar dene.',
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppTokens.spaceLg),
                FilledButton(
                  onPressed: _resume,
                  child: Text(tr('Tekrar Dene')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tarama çerçevesi: yeşil yuvarlatılmış köşe braketleri.
class _ScanFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    const r = 22.0;
    const len = 40.0;
    final w = size.width;
    final h = size.height;

    Path corner(Offset origin, double dx, double dy) {
      return Path()
        ..moveTo(origin.dx, origin.dy + dy * len)
        ..lineTo(origin.dx, origin.dy + dy * r)
        ..quadraticBezierTo(origin.dx, origin.dy, origin.dx + dx * r, origin.dy)
        ..lineTo(origin.dx + dx * len, origin.dy);
    }

    canvas.drawPath(corner(Offset.zero, 1, 1), paint);
    canvas.drawPath(corner(Offset(w, 0), -1, 1), paint);
    canvas.drawPath(corner(Offset(0, h), 1, -1), paint);
    canvas.drawPath(corner(Offset(w, h), -1, -1), paint);
  }

  @override
  bool shouldRepaint(covariant _ScanFramePainter oldDelegate) => false;
}
