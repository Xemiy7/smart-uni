import 'dart:convert';

import 'api_client.dart';
import '../utils/social_rank.dart';

class SocialService {
  SocialService._();

  static Future<Map<String, dynamic>> getSocialCard() async {
    final response = await ApiClient.get('/auth/social/card');
    return response is Map<String, dynamic> ? response : {'data': response};
  }

  static Future<Map<String, dynamic>> getFriends() async {
    final response = await ApiClient.get('/auth/social/friends');
    return response is Map<String, dynamic> ? response : {'friends': response};
  }

  static Future<Map<String, dynamic>> connectWithFriend(int friendId) async {
    final response = await ApiClient.post('/auth/social/connect', {
      'friend_id': friendId,
    });
    return response is Map<String, dynamic> ? response : {'data': response};
  }

  static String buildQrPayload(Map<String, dynamic> card) {
    final count = int.tryParse(card['social_count']?.toString() ?? '0') ?? 0;
    return jsonEncode({
      'type': 'smartuni_social',
      'user_id': card['id'],
      'username': card['username'],
      'department': card['department'],
      'matric_no': card['matric_no'],
      'level': card['level'],
      'contact_info': card['contact_info'],
      'email': card['email'],
      'bio_quote': card['bio_quote'],
      'social_count': count,
      'social_rank': SocialRank.labelFor(count),
    });
  }

  static int? parseFriendIdFromQr(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map &&
          decoded['type'] == 'smartuni_social' &&
          decoded['user_id'] != null) {
        return int.tryParse(decoded['user_id'].toString());
      }
    } catch (_) {}
    return null;
  }
}
