import 'dart:async';

import 'package:flutter/widgets.dart' hide Notification;
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/data/object/notification.dart' as ontrain_notification;
import 'package:ontrain/model/stateEnum.dart';
import 'package:ontrain/repo/notificationRepository.dart';

class NotificationController extends ChangeNotifier {
  final NotificationRepository repository;
  final AuthController authController;

  NotificationController({
    required this.repository,
    required this.authController,
  }) {
    authController.addListener(_handleAuthChanged);
    _handleAuthChanged();
  }

  List<ontrain_notification.Notification> _notifications = [];
  List<ontrain_notification.Notification> get notifications => _notifications;

  int _unreadCount = 0;
  int get unreadCount => _unreadCount;

  ViewState _state = ViewState.idle;
  ViewState get state => _state;

  String? _error;
  String? get error => _error;

  StreamSubscription<ontrain_notification.Notification>? _realtimeSubscription;
  String? _subscribedUserId;

  /// Re-fetches the list and the badge, e.g. after the app resumes from the
  /// background. Realtime reconnects on its own, but events missed while the
  /// socket was down are not replayed, so a periodic fallback is required.
  Future<void> refresh() async {
    await Future.wait([fetchNotifications(), fetchUnreadCount()]);
  }

  /// Starts or stops the Realtime subscription as the signed-in user changes.
  void _handleAuthChanged() {
    final userId = authController.user?.id;
    if (userId == _subscribedUserId) return;

    unawaited(_stopRealtime());
    _notifications = [];
    _unreadCount = 0;
    _state = ViewState.idle;
    _error = null;

    if (userId == null) {
      notifyListeners();
      return;
    }

    try {
      _realtimeSubscription = repository
          .watchNotifications(userId: userId)
          .listen(
            onNotificationReceived,
            // Realtime is best effort. Keep the last known state instead of
            // switching the whole page to an error, and let the next refresh
            // (resume or manual retry) catch up.
            onError: (Object error, StackTrace stackTrace) {},
          );
      _subscribedUserId = userId;
    } catch (_) {
      // A failed channel setup must not break sign-in: the resume refresh is
      // the fallback. Leaving _subscribedUserId null lets a later auth event
      // retry the subscription.
    }
    notifyListeners();
  }

  Future<void> _stopRealtime() async {
    final subscription = _realtimeSubscription;
    _realtimeSubscription = null;
    _subscribedUserId = null;
    await subscription?.cancel();
  }

  Future<void> fetchNotifications() async {
    final userId = authController.user?.id;
    if (userId == null) {
      _error = 'User not authenticated';
      _state = ViewState.error;
      notifyListeners();
      return;
    }

    _state = ViewState.loading;
    _error = null;
    notifyListeners();

    final result = await repository.fetchNotifications(userId: userId);
    if (result.isSuccess) {
      _notifications = result.data ?? [];
      _state = ViewState.success;
    } else {
      _notifications = [];
      _error = result.error?.message;
      _state = ViewState.error;
    }
    notifyListeners();
  }

  Future<void> fetchUnreadCount() async {
    final userId = authController.user?.id;
    if (userId == null) return;

    final result = await repository.fetchUnreadCount(userId);
    if (result.isSuccess) {
      _unreadCount = result.data ?? 0;
      notifyListeners();
    }
  }

  Future<void> markAsRead(String notificationId) async {
    final result = await repository.markAsRead(notificationId);
    if (result.isSuccess) {
      final index = _notifications.indexWhere((n) => n.id == notificationId);
      if (index != -1) {
        _notifications[index] = _notifications[index].copyWith(isRead: true);
        _unreadCount = (_unreadCount - 1).clamp(0, _unreadCount);
        notifyListeners();
      }
    }
  }

  Future<void> markAllAsRead() async {
    final userId = authController.user?.id;
    if (userId == null) return;

    final result = await repository.markAllAsRead(userId);
    if (result.isSuccess) {
      _notifications = _notifications
          .map((n) => n.copyWith(isRead: true))
          .toList();
      _unreadCount = 0;
      notifyListeners();
    }
  }

  /// Applies a notification delivered by Realtime.
  ///
  /// RLS and the channel filter already scope events to the signed-in user;
  /// the id/user checks keep a late event from a previous session out of the
  /// new list and make a duplicate delivery idempotent.
  void onNotificationReceived(ontrain_notification.Notification notification) {
    final userId = authController.user?.id;
    if (userId == null || notification.userId != userId) return;

    final index = _notifications.indexWhere((n) => n.id == notification.id);
    if (index != -1) {
      final previous = _notifications[index];
      _notifications[index] = notification;
      if (previous.isRead && !notification.isRead) {
        _unreadCount++;
      } else if (!previous.isRead && notification.isRead) {
        _unreadCount = _unreadCount > 0 ? _unreadCount - 1 : 0;
      }
      notifyListeners();
      return;
    }

    _notifications.insert(0, notification);
    if (!notification.isRead) {
      _unreadCount++;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    authController.removeListener(_handleAuthChanged);
    unawaited(_stopRealtime());
    super.dispose();
  }
}
