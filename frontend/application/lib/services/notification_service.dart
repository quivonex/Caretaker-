import '../api/api_endpoints.dart';
import '../models/notifications/notification_model.dart';
import '../models/response/dashboard_responses.dart';
import '../models/request/notification_requests.dart';
import 'base_service.dart';

class NotificationService extends BaseService {
  const NotificationService(super.api);

  Future<String> sendTo(NotificationSendRequest request) =>
      send(Endpoints.notificationsSend, request.toJson());

  /// Saves this phone's / browser's Firebase token for push notifications.
  Future<String> registerDevice(String token, String platform) =>
      send(Endpoints.notificationsDeviceRegister,
          <String, dynamic>{'token': token, 'platform': platform});

  /// Same as [registerDevice]; returns whether the server can send pushes
  /// (false when the Firebase service account is not set up on the server).
  Future<bool> registerDeviceForPush(String token, String platform) async {
    final response = await api.call(Endpoints.notificationsDeviceRegister,
        data: <String, dynamic>{'token': token, 'platform': platform});
    final data = response.raw['data'];
    return data is Map && data['push_enabled'] == true;
  }

  Future<String> unregisterDevice(String token) =>
      send(Endpoints.notificationsDeviceUnregister,
          <String, dynamic>{'token': token});

  Future<List<NotificationModel>> mine() =>
      fetchList(Endpoints.notificationsMyList, NotificationModel.fromJson);

  Future<List<NotificationModel>> unread() =>
      fetchList(Endpoints.notificationsUnread, NotificationModel.fromJson);

  Future<String> markRead(int id) =>
      send(Endpoints.notificationsMarkRead, <String, dynamic>{'notification_id': id});

  Future<String> delete(int id) =>
      send(Endpoints.notificationsDelete, <String, dynamic>{'notification_id': id});

  Future<String> markAllRead() => send(Endpoints.notificationsMarkAllRead);

  Future<String> deleteAll() => send(Endpoints.notificationsDeleteAll);

  Future<List<NotificationModel>> byType(String type) =>
      fetchList(Endpoints.notificationsFilterType, NotificationModel.fromJson, query: <String, dynamic>{'notification_type': type});

  Future<NotificationDashboard> dashboard() async {
    final response = await api.call(Endpoints.notificationsDashboard);
    return NotificationDashboard.fromJson(response.raw);
  }
}
