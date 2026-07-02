import 'api_client.dart';

class AcademicService {
  AcademicService._();

  static Future<List> getCourses() async {
    final response = await ApiClient.get('/courses');
    if (response is List) {
      return response;
    }
    if (response is Map<String, dynamic>) {
      if (response['courses'] is List) {
        return response['courses'] as List;
      }
      if (response['data'] is List) {
        return response['data'] as List;
      }
    }
    return [];
  }

  static Future<List> getResults() async {
    final response = await ApiClient.get('/results');
    if (response is List) {
      return response;
    }
    if (response is Map<String, dynamic>) {
      if (response['results'] is List) {
        return response['results'] as List;
      }
      if (response['data'] is List) {
        return response['data'] as List;
      }
    }
    return [];
  }

  static Future<Map<String, dynamic>> registerCourses(List<String> courseIds) async {
    final response = await ApiClient.post('/registrations', {
      'courseIds': courseIds,
    });
    return response is Map<String, dynamic> ? response : {'data': response};
  }
}
