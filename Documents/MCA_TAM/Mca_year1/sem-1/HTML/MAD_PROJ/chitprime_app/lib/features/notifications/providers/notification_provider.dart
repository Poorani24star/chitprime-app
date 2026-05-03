import 'package:flutter/foundation.dart';
import '../../../data/models/notification_model.dart';
import '../../../data/repositories/notification_repository.dart';

class NotificationProvider extends ChangeNotifier {
  final NotificationRepository _repo;
  List<NotificationModel> _notifications = [];
  bool _isLoading = false;

  NotificationProvider(this._repo);

  List<NotificationModel> get notifications => _notifications;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;
  List<NotificationModel> get paymentNotifications => _notifications.where((n) => n.type == 'payment').toList();
  List<NotificationModel> get auctionNotifications => _notifications.where((n) => n.type == 'auction').toList();
  List<NotificationModel> get groupNotifications => _notifications.where((n) => n.type == 'group').toList();
  bool get isLoading => _isLoading;

  Stream<List<NotificationModel>> notificationsStream(String uid) => _repo.notificationsStream(uid);

  Future<void> loadNotifications(String uid) async {
    _isLoading = true;
    notifyListeners();
    try {
      _notifications = await _repo.getNotifications(uid);
    } catch (_) {}
    _isLoading = false;
    notifyListeners();
  }

  void updateFromStream(List<NotificationModel> notifs) {
    _notifications = notifs;
    notifyListeners();
  }

  Future<void> markAsRead(String notifId) async {
    await _repo.markAsRead(notifId);
    final idx = _notifications.indexWhere((n) => n.notificationId == notifId);
    if (idx != -1) {
      _notifications[idx] = _notifications[idx].copyWith(isRead: true);
      notifyListeners();
    }
  }

  Future<void> markAllAsRead(String uid) async {
    await _repo.markAllAsRead(uid);
    _notifications = _notifications.map((n) => n.copyWith(isRead: true)).toList();
    notifyListeners();
  }
}
