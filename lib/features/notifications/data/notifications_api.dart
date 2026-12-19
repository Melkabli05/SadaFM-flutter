import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/core/network/cursor_query.dart';

class NotificationsApi {
  const NotificationsApi(this.http);
  final ApiClient http;
  Future<ApiResponse> notifications({
    int size = 20,
    String? afterCreatedAt,
    String? afterId,
  }) => http.request('GET', [
    'notifications',
  ], query: cursorQuery(size, 50, afterCreatedAt, afterId));
  Future<ApiResponse> registerPush(String token, String platform) =>
      http.request(
        'POST',
        ['notifications', 'push-subscriptions'],
        body: {'token': token, 'platform': platform},
      );
  Future<ApiResponse> removePush(String token) => http.request(
    'DELETE',
    ['notifications', 'push-subscriptions'],
    body: {'token': token},
  );
  Future<ApiResponse> unreadCount() =>
      http.request('GET', ['notifications', 'unread-count']);
  Future<ApiResponse> read(String id) =>
      http.request('PATCH', ['notifications', id, 'read']);
  Future<ApiResponse> readThrough(String notificationId) => http.request(
    'POST',
    ['notifications', 'mark-read-through', notificationId],
  );
  Future<ApiResponse> removeNotification(String id) =>
      http.request('DELETE', ['notifications', id]);
  Future<ApiResponse> clearNotifications(NotificationFilter filter) =>
      http.request('DELETE', ['notifications'], query: {'filter': filter.name});
}

enum NotificationFilter { all, unread, live, social }
