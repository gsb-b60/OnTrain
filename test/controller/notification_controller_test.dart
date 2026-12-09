import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/notificationController.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/notification.dart' as ontrain_notification;
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/model/stateEnum.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:ontrain/repo/notificationRepository.dart';

import '../test_utils/mock_supabase.mocks.dart';

class _FakeAuthrepo extends Authrepo {
  _FakeAuthrepo() : super(supabaseClient: MockSupabaseClient());

  @override
  Future<Result<UserData>> getCurrentUser() async {
    return Result.success(
      UserData(
        id: 'user-1',
        email: 'client@test.com',
        fullName: 'Test Client',
        role: UserRole.client,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<Result<String>> signOut() async => Result.success('signed out');
}

class _FakeNotificationRepository extends NotificationRepository {
  _FakeNotificationRepository({required this.items, this.failWrites = false})
    : super(supabaseClient: MockSupabaseClient()) {
    _events = StreamController<ontrain_notification.Notification>.broadcast(
      onCancel: () => watchCanceled = true,
    );
  }

  final List<ontrain_notification.Notification> items;
  final bool failWrites;
  final List<String> markedRead = [];
  int markAllCalls = 0;
  int fetchNotificationsCalls = 0;
  int fetchUnreadCountCalls = 0;
  bool watchCanceled = false;
  late final StreamController<ontrain_notification.Notification> _events;

  @override
  Stream<ontrain_notification.Notification> watchNotifications({
    required String userId,
  }) {
    return _events.stream;
  }

  void emit(ontrain_notification.Notification notification) {
    items.insert(0, notification);
    _events.add(notification);
  }

  @override
  Future<Result<List<ontrain_notification.Notification>>> fetchNotifications({
    required String userId,
    int limit = 20,
    int offset = 0,
  }) async {
    fetchNotificationsCalls++;
    return Result.success(List.of(items));
  }

  @override
  Future<Result<int>> fetchUnreadCount(String userId) async {
    fetchUnreadCountCalls++;
    return Result.success(items.where((n) => !n.isRead).length);
  }

  @override
  Future<Result<void>> markAsRead(String notificationId) async {
    if (failWrites) {
      return Result.failure(RepoError(message: 'network down', code: 500));
    }
    markedRead.add(notificationId);
    final index = items.indexWhere((n) => n.id == notificationId);
    if (index != -1) {
      items[index] = items[index].copyWith(isRead: true);
    }
    return Result.success(null);
  }

  @override
  Future<Result<void>> markAllAsRead(String userId) async {
    if (failWrites) {
      return Result.failure(RepoError(message: 'network down', code: 500));
    }
    markAllCalls++;
    for (var i = 0; i < items.length; i++) {
      items[i] = items[i].copyWith(isRead: true);
    }
    return Result.success(null);
  }
}

final _unread = ontrain_notification.Notification(
  id: 'notification-1',
  userId: 'user-1',
  type: 'booking_confirmed',
  title: 'Booking confirmed',
  body: 'Your session with Mai is confirmed.',
  isRead: false,
  createdAt: DateTime(2026, 12, 1, 9, 30),
);

final _read = ontrain_notification.Notification(
  id: 'notification-2',
  userId: 'user-1',
  type: 'booking_completed',
  title: 'Session completed',
  body: 'How did it go? Leave a review.',
  isRead: true,
  createdAt: DateTime(2026, 11, 28, 18),
);

final _alsoUnread = ontrain_notification.Notification(
  id: 'notification-3',
  userId: 'user-1',
  type: 'payout_completed',
  title: 'Payout completed',
  body: 'Your payout is on the way.',
  isRead: false,
  createdAt: DateTime(2026, 11, 25, 12),
);

Future<NotificationController> _buildController(
  _FakeNotificationRepository repository,
) async {
  final auth = AuthController(repo: _FakeAuthrepo());
  await auth.getCurrentUserData();

  final controller = NotificationController(
    repository: repository,
    authController: auth,
  );
  addTearDown(controller.dispose);
  return controller;
}

void main() {
  test(
    'markAsRead clears the row and decrements the badge on a void success',
    () async {
      final repository = _FakeNotificationRepository(items: [_unread, _read]);
      final controller = await _buildController(repository);

      await controller.fetchNotifications();
      await controller.fetchUnreadCount();
      expect(controller.unreadCount, 1);

      await controller.markAsRead(_unread.id);

      expect(repository.markedRead, [_unread.id]);
      expect(
        controller.notifications.singleWhere((n) => n.id == _unread.id).isRead,
        isTrue,
      );
      expect(controller.unreadCount, 0);
    },
  );

  test('markAllAsRead clears the badge on a void success', () async {
    final repository = _FakeNotificationRepository(
      items: [_unread, _read, _alsoUnread],
    );
    final controller = await _buildController(repository);

    await controller.fetchNotifications();
    await controller.fetchUnreadCount();
    expect(controller.notifications.length, 3);
    expect(controller.unreadCount, 2);

    await controller.markAllAsRead();

    expect(repository.markAllCalls, 1);
    expect(controller.unreadCount, 0);
    expect(controller.notifications.every((n) => n.isRead), isTrue);
  });

  test('a failed write leaves the badge untouched', () async {
    final repository = _FakeNotificationRepository(
      items: [_unread, _alsoUnread],
      failWrites: true,
    );
    final controller = await _buildController(repository);

    await controller.fetchNotifications();
    await controller.fetchUnreadCount();
    expect(controller.unreadCount, 2);

    await controller.markAllAsRead();
    await controller.markAsRead(_unread.id);

    expect(controller.unreadCount, 2);
    expect(controller.notifications.every((n) => !n.isRead), isTrue);
  });

  test(
    'fetchNotifications keeps a successful empty page out of the error state',
    () async {
      final controller = await _buildController(
        _FakeNotificationRepository(items: []),
      );

      await controller.fetchNotifications();

      expect(controller.state, ViewState.success);
      expect(controller.error, isNull);
      expect(controller.notifications, isEmpty);
    },
  );

  test(
    'a realtime insert updates the list and badge without a refetch',
    () async {
      final repository = _FakeNotificationRepository(items: [_unread]);
      final controller = await _buildController(repository);

      await controller.fetchNotifications();
      await controller.fetchUnreadCount();
      final listFetches = repository.fetchNotificationsCalls;
      final countFetches = repository.fetchUnreadCountCalls;

      repository.emit(_alsoUnread);
      await Future<void>.delayed(Duration.zero);

      expect(controller.notifications.first.id, _alsoUnread.id);
      expect(controller.unreadCount, 2);
      expect(repository.fetchNotificationsCalls, listFetches);
      expect(repository.fetchUnreadCountCalls, countFetches);
    },
  );

  test('a duplicate realtime insert does not double-count the badge', () async {
    final repository = _FakeNotificationRepository(items: [_unread]);
    final controller = await _buildController(repository);

    await controller.fetchNotifications();
    await controller.fetchUnreadCount();

    repository.emit(_unread);
    repository.emit(_unread);
    await Future<void>.delayed(Duration.zero);

    expect(controller.notifications, hasLength(1));
    expect(controller.unreadCount, 1);
  });

  test('a realtime insert for another user is ignored', () async {
    final repository = _FakeNotificationRepository(items: [_unread]);
    final controller = await _buildController(repository);

    await controller.fetchNotifications();
    await controller.fetchUnreadCount();

    repository.emit(
      ontrain_notification.Notification(
        id: 'notification-other',
        userId: 'someone-else',
        type: 'booking_confirmed',
        title: 'Not yours',
        body: 'This must not appear.',
        isRead: false,
        createdAt: DateTime(2026, 12, 9),
      ),
    );
    await Future<void>.delayed(Duration.zero);

    expect(controller.notifications.map((n) => n.id), [_unread.id]);
    expect(controller.unreadCount, 1);
  });

  test('signing out tears the channel down and clears cached rows', () async {
    final repository = _FakeNotificationRepository(
      items: [_unread, _alsoUnread],
    );
    final controller = await _buildController(repository);

    await controller.fetchNotifications();
    await controller.fetchUnreadCount();

    await controller.authController.signOut();
    await Future<void>.delayed(Duration.zero);

    expect(repository.watchCanceled, isTrue);
    expect(controller.notifications, isEmpty);
    expect(controller.unreadCount, 0);

    repository.emit(_alsoUnread);
    await Future<void>.delayed(Duration.zero);
    expect(controller.notifications, isEmpty);
  });

  test('refresh re-fetches both the list and the badge', () async {
    final repository = _FakeNotificationRepository(items: [_unread]);
    final controller = await _buildController(repository);

    await controller.refresh();

    expect(repository.fetchNotificationsCalls, 1);
    expect(repository.fetchUnreadCountCalls, 1);
  });
}
