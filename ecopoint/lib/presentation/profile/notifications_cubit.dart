import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/data/data_change_bus.dart';
import '../../core/di.dart';
import '../../data/models/app_notification.dart';
import '../../data/repositories/notifications_repository.dart';

class NotificationsState {
  const NotificationsState({required this.items, required this.unread});

  final List<AppNotification> items;
  final int unread;

  static const empty = NotificationsState(items: [], unread: 0);
}

class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit() : super(NotificationsState.empty) {
    _sub = sl<DataChangeBus>().stream.listen((_) => refresh());
    refresh();
  }

  late StreamSubscription<DataChangeType> _sub;

  Future<void> refresh() async {
    final repo = sl<NotificationsRepository>();
    emit(NotificationsState(items: repo.all(), unread: repo.unreadCount()));
  }

  Future<void> markAllRead() async {
    await sl<NotificationsRepository>().markAllRead();
    await refresh();
  }

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}
