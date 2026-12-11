import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/core/network/cursor_query.dart';

/// Route adapter; response DTOs remain unverified.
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
  Future<ApiResponse> unreadCount() =>
      http.request('GET', ['notifications', 'unread-count']);
  Future<ApiResponse> read(String id) =>
      http.request('PATCH', ['notifications', id, 'read']);
  Future<ApiResponse> readAll() =>
      http.request('POST', ['notifications', 'mark-all-read']);
  Future<ApiResponse> removeNotification(String id) =>
      http.request('DELETE', ['notifications', id]);
  Future<ApiResponse> clearNotifications(NotificationFilter filter) =>
      http.request('DELETE', ['notifications'], query: {'filter': filter.name});
}

enum NotificationFilter { all, unread, live, social }
