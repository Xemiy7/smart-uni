import 'api_client.dart';

class AnnouncementService {
  AnnouncementService._();

  static List _parseList(dynamic response) {
    if (response is List) return response;
    if (response is Map<String, dynamic>) {
      if (response['announcements'] is List) {
        return response['announcements'] as List;
      }
      if (response['data'] is List) {
        return response['data'] as List;
      }
    }
    return [];
  }

  static Future<List> getAnnouncements() async {
    final response = await ApiClient.get('/announcements');
    return _parseList(response);
  }

  static Future<List> getGeneralAnnouncements() async {
    final response = await ApiClient.get('/announcements?scope=general');
    return _parseList(response);
  }

  static Future<List> getDepartmentAnnouncements() async {
    final response = await ApiClient.get('/announcements?scope=department');
    return _parseList(response);
  }

  static Future<List> getSentMessageHistory() async {
    final response = await ApiClient.get('/staff/messages/history');
    return _parseList(response);
  }

  static Future<Map<String, dynamic>> createAnnouncement(
    String title,
    String message,
    String targetRole,
  ) async {
    final response = await ApiClient.post('/announcements', {
      'title': title,
      'message': message,
      'targetRole': targetRole,
    });
    return response is Map<String, dynamic> ? response : {'data': response};
  }
}
