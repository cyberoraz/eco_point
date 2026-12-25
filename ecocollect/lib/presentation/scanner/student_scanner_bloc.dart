import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/qr/qr_codec.dart';
import '../../core/qr/qr_payload.dart';
import '../../core/l10n/app_strings.dart';

/// Öğrenci kimlik QR okuma bloğu.
///
/// Yalnızca `type == "student"` içeriği kabul edilir; teslimat makbuzu
/// QR'ı veya bilinmeyen içerikler hata olarak raporlanır.
class StudentScannerBloc extends Bloc<StudentScannerEvent, StudentScannerState> {
  StudentScannerBloc() : super(StudentScannerState()) {
    on<StudentQrDetected>(_onDetected);
    on<StudentScanReset>(_onReset);
  }

  void _onDetected(
    StudentQrDetected event,
    Emitter<StudentScannerState> emit,
  ) {
    if (state.status == StudentScanStatus.valid) {
      return; // Aynı içerik tekrar işlenmez.
    }
    try {
      final payload = QrCodec.decode(event.raw);
      if (payload is! StudentQrPayload) {
        emit(
          state.copyWith(
            status: StudentScanStatus.rejected,
            message: payload is CollectionReceiptQrPayload
                ? tr('Bu bir teslimat makbuzu; buraya öğrenci kimlik QR okutulmalı.')
                : tr('Desteklenmeyen QR türü.'),
          ),
        );
        return;
      }
      emit(
        StudentScannerState(
          status: StudentScanStatus.valid,
          student: payload,
        ),
      );
    } on QrPayloadException catch (e) {
      emit(
        state.copyWith(
          status: StudentScanStatus.rejected,
          message: tr('QR okunamadı: {hata}', {'hata': e.message}),
        ),
      );
    } on Object {
      emit(
        state.copyWith(
          status: StudentScanStatus.rejected,
          message: tr('QR okunamadı; tekrar deneyin.'),
        ),
      );
    }
  }

  void _onReset(_, Emitter<StudentScannerState> emit) {
    emit(StudentScannerState());
  }
}

abstract class StudentScannerEvent {
  StudentScannerEvent();
}

class StudentQrDetected extends StudentScannerEvent {
  StudentQrDetected(this.raw);

  final String raw;
}

class StudentScanReset extends StudentScannerEvent {
  StudentScanReset();
}

enum StudentScanStatus { scanning, valid, rejected }

class StudentScannerState {
  StudentScannerState({
    this.status = StudentScanStatus.scanning,
    this.student,
    this.message,
  });

  final StudentScanStatus status;
  final StudentQrPayload? student;
  final String? message;

  StudentScannerState copyWith({
    StudentScanStatus? status,
    StudentQrPayload? student,
    String? message,
  }) =>
      StudentScannerState(
        status: status ?? this.status,
        student: student ?? this.student,
        message: message ?? this.message,
      );
}
