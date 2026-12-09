import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/repo/notificationRepository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeRealtimeChannel implements RealtimeChannel {
  _FakeRealtimeChannel(this.topicName);

  final String topicName;
  PostgresChangeEvent? event;
  String? table;
  PostgresChangeFilter? filter;
  bool subscribed = false;
  void Function(PostgresChangePayload payload)? _onChange;

  @override
  RealtimeChannel onPostgresChanges({
    required PostgresChangeEvent event,
    String? schema,
    String? table,
    PostgresChangeFilter? filter,
    required void Function(PostgresChangePayload payload) callback,
  }) {
    this.event = event;
    this.table = table;
    this.filter = filter;
    _onChange = callback;
    return this;
  }

  @override
  RealtimeChannel subscribe([
    void Function(RealtimeSubscribeStatus status, Object? error)? callback,
    Duration? timeout,
  ]) {
    subscribed = true;
    return this;
  }

  void emit(Map<String, dynamic> record) {
    _onChange!(
      PostgresChangePayload(
        schema: 'public',
        table: 'notifications',
        commitTimestamp: DateTime.utc(2026, 12, 9),
        eventType: PostgresChangeEvent.insert,
        newRecord: record,
        oldRecord: const {},
        errors: null,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSupabaseClient implements SupabaseClient {
  final List<_FakeRealtimeChannel> channels = [];
  final List<RealtimeChannel?> removedChannels = [];

  @override
  RealtimeChannel channel(
    String? name, {
    RealtimeChannelConfig? opts = const RealtimeChannelConfig(),
  }) {
    final channel = _FakeRealtimeChannel(name ?? '');
    channels.add(channel);
    return channel;
  }

  @override
  Future<String> removeChannel(RealtimeChannel? channel) async {
    removedChannels.add(channel);
    return 'ok';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Map<String, dynamic> _record({
  String id = 'notification-1',
  String userId = 'user-1',
  String title = 'New booking',
}) {
  return {
    'id': id,
    'user_id': userId,
    'type': 'booking_confirmed',
    'title': title,
    'body': 'Your session is confirmed.',
    'data': <String, dynamic>{},
    'is_read': false,
    'created_at': '2026-12-09T08:30:00Z',
  };
}

void main() {
  test(
    'watchNotifications filters inserts by user and removes the channel',
    () async {
      final client = _FakeSupabaseClient();
      final repository = NotificationRepository(supabaseClient: client);

      final notificationFuture = repository
          .watchNotifications(userId: 'user-1')
          .first;

      final channel = client.channels.single;
      expect(channel.subscribed, isTrue);
      expect(channel.topicName, startsWith('notifications:user-1:'));
      expect(channel.event, PostgresChangeEvent.insert);
      expect(channel.table, 'notifications');
      expect(channel.filter?.column, 'user_id');
      expect(channel.filter?.value, 'user-1');

      channel.emit(_record());
      final notification = await notificationFuture;

      expect(notification.id, 'notification-1');
      expect(notification.userId, 'user-1');
      expect(notification.title, 'New booking');
      expect(notification.isRead, isFalse);

      await Future<void>.delayed(Duration.zero);
      expect(client.removedChannels, [channel]);
    },
  );

  test('each subscription uses its own channel topic', () async {
    final client = _FakeSupabaseClient();
    final repository = NotificationRepository(supabaseClient: client);

    final first = repository
        .watchNotifications(userId: 'user-1')
        .listen((_) {});
    final secondFuture = repository.watchNotifications(userId: 'user-1').first;

    expect(client.channels, hasLength(2));
    expect(
      client.channels.map((channel) => channel.topicName).toSet(),
      hasLength(2),
    );

    client.channels.last.emit(_record(id: 'notification-2'));
    expect((await secondFuture).id, 'notification-2');
    await first.cancel();
  });
}
