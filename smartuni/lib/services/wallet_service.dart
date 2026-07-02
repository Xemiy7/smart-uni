import 'api_client.dart';

class WalletService {
  WalletService._();

  static Future<Map<String, dynamic>> getBalance() async {
    final response = await ApiClient.get('/wallet/balance');
    return response is Map<String, dynamic> ? response : {'data': response};
  }

  static Future<Map<String, dynamic>> getBalanceForUser(String userId) async {
    if (userId.isEmpty) {
      return await getBalance();
    }
    final response = await ApiClient.get('/wallet/$userId');
    return response is Map<String, dynamic> ? response : {'data': response};
  }

  static Future<Map<String, dynamic>> createFeedingSession(
    String vendorId,
    double amount,
    String pin,
  ) async {
    final response = await ApiClient.post('/wallet/feeding/session', {
      'vendor_id': vendorId,
      'amount': amount,
      'pin': pin,
    });
    return response is Map<String, dynamic> ? response : {'data': response};
  }

  static Future<Map<String, dynamic>> getFeedingSession(String sessionId) async {
    final response = await ApiClient.get('/wallet/feeding/session/$sessionId');
    return response is Map<String, dynamic> ? response : {'data': response};
  }

  static Future<Map<String, dynamic>> getTodayEarnings() async {
    final response = await ApiClient.get('/wallet/vendor/today-earnings');
    return response is Map<String, dynamic> ? response : {'data': response};
  }

  static Future<Map<String, dynamic>> completeFeedingPayment(
    String qrPayload,
  ) async {
    final response = await ApiClient.post('/wallet/feeding/complete', {
      'qr_payload': qrPayload,
    });
    return response is Map<String, dynamic> ? response : {'data': response};
  }

  static Future<Map<String, dynamic>> payVendor(
    String studentId,
    String vendorId,
    double amount,
    String pin,
  ) async {
    final response = await ApiClient.post('/wallet/pay-vendor', {
      'student_id': studentId,
      'vendor_id': vendorId,
      'amount': amount,
      'pin': pin,
    });
    return response is Map<String, dynamic> ? response : {'data': response};
  }

  static Future<Map<String, dynamic>> getTransferDailyLimit() async {
    final response = await ApiClient.get('/wallet/transfer/daily-limit');
    return response is Map<String, dynamic> ? response : {'data': response};
  }

  static Future<Map<String, dynamic>> createTransferSession(
    double amount,
    String pin,
  ) async {
    final response = await ApiClient.post('/wallet/transfer/session', {
      'amount': amount,
      'pin': pin,
    });
    return response is Map<String, dynamic> ? response : {'data': response};
  }

  static Future<Map<String, dynamic>> getTransferSession(String sessionId) async {
    final response = await ApiClient.get('/wallet/transfer/session/$sessionId');
    return response is Map<String, dynamic> ? response : {'data': response};
  }

  static Future<Map<String, dynamic>> completeTransferPayment(
    String qrPayload,
  ) async {
    final response = await ApiClient.post('/wallet/transfer/complete', {
      'qr_payload': qrPayload,
    });
    return response is Map<String, dynamic> ? response : {'data': response};
  }

  static Future<Map<String, dynamic>> transfer(
    String recipientId,
    double amount,
    String pin,
  ) async {
    final response = await ApiClient.post('/wallet/transfer', {
      'recipientId': recipientId,
      'amount': amount,
      'pin': pin,
    });
    return response is Map<String, dynamic> ? response : {'data': response};
  }

  static Future<List<Map<String, dynamic>>> getTransactionHistory() async {
    final response = await ApiClient.get('/wallet/history');
    if (response is Map<String, dynamic>) {
      final txns = response['transactions'];
      if (txns is List) {
        return txns
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }
    }
    if (response is List) {
      return response
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }
    return [];
  }
}
