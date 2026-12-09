import 'dart:async';

import 'package:ontrain/data/object/notification.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NotificationRepository {
  final SupabaseClient _supabaseClient;
  int _channelSequence = 0;

  NotificationRepository({SupabaseClient? supabaseClient})
    : _supabaseClient = supabaseClient ?? Supabase.instance.client;

  /// Streams newly inserted notifications addressed to [userId].
  ///
  /// The Realtime channel is created lazily when the stream is listened to and
  /// removed again when the listener cancels, so the controller can tear it
  /// down on sign-out. Each call uses a unique topic: Supabase keeps a channel
  /// registered until `removeChannel` completes, and re-using the same topic
  /// right after a sign-out/sign-in would make the second `subscribe()` throw.
  Stream<Notification> watchNotifications({required String userId}) {
    late final StreamController<Notification> controller;
    RealtimeChannel? channel;

    controller = StreamController<Notification>(
      onListen: () {
        channel = _supabaseClient
            .channel('notifications:$userId:${_channelSequence++}')
            .onPostgresChanges(
              event: PostgresChangeEvent.insert,
              schema: 'public',
              table: 'notifications',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'user_id',
                value: userId,
              ),
              callback: (payload) {
                if (controller.isClosed) return;
                try {
                  controller.add(Notification.fromMap(payload.newRecord));
                } catch (error, stackTrace) {
                  controller.addError(error, stackTrace);
                }
              },
            )
            .subscribe();
      },
      onCancel: () async {
        final activeChannel = channel;
        channel = null;
        try {
          if (activeChannel != null) {
            await _supabaseClient.removeChannel(activeChannel);
          }
        } finally {
          if (!controller.isClosed) {
            await controller.close();
          }
        }
      },
    );

    return controller.stream;
  }

  Future<Result<List<Notification>>> fetchNotifications({
    required String userId,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final response = await _supabaseClient
          .from('notifications')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      final notifications = response
          .map((e) => Notification.fromMap(e))
          .toList();

      return Result.success(notifications);
    } catch (e) {
      return Result.failure(
        RepoError(message: 'Error fetching notifications: $e', code: 500),
      );
    }
  }

  Future<Result<int>> fetchUnreadCount(String userId) async {
    try {
      final response = await _supabaseClient
          .from('notifications')
          .select('id')
          .eq('user_id', userId)
          .eq('is_read', false)
          .count();

      return Result.success(response.count);
    } catch (e) {
      return Result.failure(
        RepoError(message: 'Error fetching unread count: $e', code: 500),
      );
    }
  }

  Future<Result<void>> markAsRead(String notificationId) async {
    try {
      await _supabaseClient
          .from('notifications')
          .update({'is_read': true})
          .eq('id', notificationId);

      return Result.success(null);
    } catch (e) {
      return Result.failure(
        RepoError(message: 'Error marking notification as read: $e', code: 500),
      );
    }
  }

  Future<Result<void>> markAllAsRead(String userId) async {
    try {
      await _supabaseClient
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', userId)
          .eq('is_read', false);

      return Result.success(null);
    } catch (e) {
      return Result.failure(
        RepoError(
          message: 'Error marking all notifications as read: $e',
          code: 500,
        ),
      );
    }
  }
}
