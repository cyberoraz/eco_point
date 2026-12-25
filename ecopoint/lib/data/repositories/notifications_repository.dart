import 'package:uuid/uuid.dart';

import '../../core/data/data_change_bus.dart';
import '../../core/di.dart';
import '../datasources/local_data_source.dart';
import '../models/app_notification.dart';

/// Uygulama içi bildirimler (yerel olarak Hive'da saklanır).
abstract final class NotificationFactory {
  static AppNotification create({
    required String title,
    required String message,
  }) {
    return AppNotification(
      id: const Uuid().v4(),
      title: title,
      message: message,
      createdAt: DateTime.now(),
      isRead: false,
    );
  }
}

class NotificationsRepository {
  NotificationsRepository(this._bus);

  final DataChangeBus _bus;

  LocalDataSource get _ds => sl<LocalDataSource>();

  List<AppNotification> all() {
    final list = _ds.notifications().values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  int unreadCount() => all().where((n) => !n.isRead).length;

  Future<void> add({required String title, required String message}) async {
    final n = NotificationFactory.create(title: title, message: message);
    await _ds.notifications().put(n.id, n);
    _bus.notify(DataChangeType.notifications);
  }

  Future<void> markAllRead() async {
    for (final n in _ds.notifications().values.toList()) {
      if (!n.isRead) {
        n.isRead = true;
        await _ds.notifications().put(n.id, n);
      }
    }
    _bus.notify(DataChangeType.notifications);
  }
}
