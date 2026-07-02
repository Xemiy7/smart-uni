import 'api_client.dart';

class SuperadminService {
  SuperadminService._();

  static List<Map<String, dynamic>> _parseList(dynamic response) {
    if (response is List) {
      return response
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return [];
  }

  static Future<List<Map<String, dynamic>>> getPendingRegistrations() async {
    final response = await ApiClient.get('/admin/registrations/pending');
    return _parseList(response);
  }

  static Future<List<Map<String, dynamic>>> getAllUsers() async {
    final response = await ApiClient.get('/admin/superadmin/users');
    return _parseList(response);
  }

  static Future<void> approveRegistration(String userId) async {
    await ApiClient.put('/admin/registrations/$userId/approve', {});
  }

  static Future<void> rejectRegistration(String userId, {String? reason}) async {
    await ApiClient.put('/admin/registrations/$userId/reject', {
      if (reason != null) 'reason': reason,
    });
  }

  static Future<void> deleteUser(String userId) async {
    await ApiClient.delete('/admin/superadmin/users/$userId');
  }

  static Future<void> updateUserStatus(String userId, String status) async {
    await ApiClient.put('/admin/superadmin/users/$userId/status', {
      'status': status,
    });
  }
}
