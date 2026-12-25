import 'dart:async';

/// Basit veri değişim olay bus'ı.
///
/// Repository'lerdeki her yazma işlemi [notify] çağırır; ekranlardaki
/// cubit'ler bu akışı dinleyip verilerini yeniler. Böylece ekranlar
/// birbirini doğrudan çağırmak zorunda kalmaz.
class DataChangeBus {
  final StreamController<DataChangeType> _controller =
      StreamController<DataChangeType>.broadcast();

  Stream<DataChangeType> get stream => _controller.stream;

  void notify(DataChangeType type) {
    if (!_controller.isClosed) {
      _controller.add(type);
    }
  }

  void dispose() {
    _controller.close();
  }
}

enum DataChangeType { profile, points, receipts, rewards, notifications }
