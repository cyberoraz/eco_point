import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/theme/app_colors.dart';
import '../common/widgets.dart';
import 'student_scanner_bloc.dart';
import '../../core/l10n/app_strings.dart';

/// Öğrenci kimlik QR okutma ekranı (yalnızca `student` türü kabul edilir).
class StudentScanScreen extends StatefulWidget {
  StudentScanScreen({super.key});

  @override
  State<StudentScanScreen> createState() => _StudentScanScreenState();
}

class _StudentScanScreenState extends State<StudentScanScreen> {
  final MobileScannerController _controller = MobileScannerController(
    autoStart: true,
    detectionSpeed: DetectionSpeed.normal,
  );

  bool _handled = false;
  GoRouter? _router;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final router = GoRouter.of(context);
    if (!identical(router, _router)) {
      _router?.routerDelegate.removeListener(_onLocationChanged);
      _router = router..routerDelegate.addListener(_onLocationChanged);
    }
  }

  @override
  void dispose() {
    _router?.routerDelegate.removeListener(_onLocationChanged);
    _controller.dispose();
    super.dispose();
  }

  /// Tarama ekranına geri dönüldüğünde kamera ve tarama durumu yenilenir.
  /// Böylece "Yeni Teslimat" sonrası tekrar QR okutulabilir.
  void _onLocationChanged() {
    if (!mounted) {
      return;
    }
    final isScanScreen = _router?.state.matchedLocation == '/collect';
    if (isScanScreen) {
      if (_handled) {
        _handled = false;
        context.read<StudentScannerBloc>().add(StudentScanReset());
      }
      unawaited(_startScanner());
    } else {
      unawaited(_stopScanner());
    }
  }

  Future<void> _startScanner() async {
    try {
      await _controller.start();
    } on Object {
      // Kamera başlatılamazsa tarama ekranı yeniden denenebilir kalır.
    }
  }

  Future<void> _stopScanner() async {
    try {
      await _controller.stop();
    } on Object {
      // Kamera zaten kapalı olabilir.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Öğrenci QR Okut')),
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () => context.go('/home'),
        ),
      ),
      body: BlocConsumer<StudentScannerBloc, StudentScannerState>(
        listener: (context, state) {
          if (state.status == StudentScanStatus.valid && !_handled) {
            _handled = true;
            unawaited(_controller.stop());
            context.push('/collect/weigh', extra: state.student);
          } else if (state.status == StudentScanStatus.rejected &&
              state.message != null) {
            showEcoSnack(context, state.message!, error: true);
            // Kısa beklemeden sonra yeniden tarama için sıfırla.
            final bloc = context.read<StudentScannerBloc>();
            Future<void>.delayed(Duration(seconds: 2), () {
              if (mounted) {
                bloc.add(StudentScanReset());
              }
            });
          }
        },
        builder: (context, state) {
          if (state.status == StudentScanStatus.valid) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle, color: AppColors.accent, size: 64),
                  SizedBox(height: 12),
                  Text(tr('Doğrulandı, tartım ekranı açılıyor...')),
                ],
              ),
            );
          }
          return Stack(
            children: [
              MobileScanner(
                controller: _controller,
                onDetect: (capture) {
                  final barcode = capture.barcodes.firstOrNull;
                  final value = barcode?.rawValue;
                  if (value != null && value.isNotEmpty) {
                    context.read<StudentScannerBloc>().add(
                      StudentQrDetected(value),
                    );
                  }
                },
              ),
              // Görünürlük penceresi.
              Positioned.fill(
                child: IgnorePointer(
                  child: Center(
                    child: Container(
                      width: MediaQuery.of(context).size.width * 0.75,
                      height: MediaQuery.of(context).size.width * 0.75,
                      decoration: BoxDecoration(
                        border: Border.all(width: 3, color: Colors.white),
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 24,
                right: 24,
                bottom: 48,
                child: Container(
                  padding: EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    tr(
                    'Öğrencinin EcoPoint uygulamasındaki kimlik QR kodunu kutucuğun içine tutun. Yalnızca öğrenci QR kabul edilir.',
                  ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
