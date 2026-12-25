import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/di.dart';
import '../../core/qr/qr_codec.dart';
import '../../core/qr/qr_payload.dart';
import '../../data/repositories/points_repository.dart';
import '../../data/repositories/receipts_repository.dart';
import '../../core/l10n/app_strings.dart';

class ReceivedReceipt {
  ReceivedReceipt(this.payload, {required this.alreadyProcessed});
  final CollectionReceiptQrPayload payload;
  final bool alreadyProcessed;
}

abstract class ReceiptScannerState {
  ReceiptScannerState();
}

class ReceiptScannerIdle extends ReceiptScannerState {
  ReceiptScannerIdle();
}

/// Geçerli teslimat QR kodu okundu; onay ekranına geçilir.
class ReceiptScannedValid extends ReceiptScannerState {
  ReceiptScannedValid(this.payload, {required this.alreadyProcessed});
  final CollectionReceiptQrPayload payload;
  final bool alreadyProcessed;
}

/// Tarama başarısız; kullanıcıya [message] gösterilir.
class ReceiptScanFailed extends ReceiptScannerState {
  ReceiptScanFailed(this.message, {required this.unsupported});
  final String message;
  final bool unsupported;
}

/// EcoPoint ana ekranındaki "QR Kod Tara" akışı.
///
/// Yalnızca `collection_receipt` türü QR kabul edilir; `student` QR
/// (öğrenci QR) bu uygulamada geçersizdir.
class ReceiptScannerBloc
    extends Bloc<ReceiptScannerEvent, ReceiptScannerState> {
  ReceiptScannerBloc() : super(ReceiptScannerIdle()) {
    on<ReceiptQrRawScanned>(_onRaw);
    on<ReceiptScannerReset>(_onReset);
  }

  bool _processing = false;

  Future<void> _onRaw(
    ReceiptQrRawScanned event,
    Emitter<ReceiptScannerState> emit,
  ) async {
    if (_processing) {
      return; // Aynı QR'in çift tetiklenmesini engelle.
    }
    _processing = true;
    try {
      final payload = QrCodec.decode(event.raw);
      if (payload is! CollectionReceiptQrPayload) {
        // student QR veya başka tür.
        emit(
          ReceiptScanFailed(
            tr(
              'Bu QR kod öğrenci kartı gibi görünüyor. Görevli uygulamasındaki teslimat sonucu QR kodunu okutmalısın.',
            ),
            unsupported: true,
          ),
        );
        return;
      }
      final dup = sl<ReceiptsRepository>().contains(payload.transactionId);
      final earned = sl<PointsRepository>().containsSource(
        payload.transactionId,
      );
      emit(ReceiptScannedValid(payload, alreadyProcessed: dup || earned));
    } on QrPayloadException catch (e) {
      emit(ReceiptScanFailed(e.message, unsupported: e.unsupported));
    } on FormatException {
      emit(
        ReceiptScanFailed(
          tr('QR kodu bozuk veya tanınamadı.'),
          unsupported: true,
        ),
      );
    } finally {
      _processing = false;
    }
  }

  Future<void> _onReset(
    ReceiptScannerReset event,
    Emitter<ReceiptScannerState> emit,
  ) async {
    emit(ReceiptScannerIdle());
  }
}

// Events -------------------------------------------------------------------

abstract class ReceiptScannerEvent {
  ReceiptScannerEvent();
}

class ReceiptQrRawScanned extends ReceiptScannerEvent {
  ReceiptQrRawScanned(this.raw);
  final String raw;
}

class ReceiptScannerReset extends ReceiptScannerEvent {
  ReceiptScannerReset();
}

/// Kullanılmayan yardımcı (testler için referans).
final qrCodecSupportedVersion = QrCodec.supportedVersion;
