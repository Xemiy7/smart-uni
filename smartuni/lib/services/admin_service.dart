import 'api_client.dart';

class AdminService {
  AdminService._();

  static Future<List> getAllUsers() async {
    final response = await ApiClient.get('/admin/users');
    List users = [];
    if (response is List) {
      users = response;
    } else if (response is Map<String, dynamic>) {
      if (response['users'] is List) {
        users = response['users'] as List;
      } else if (response['data'] is List) {
        users = response['data'] as List;
      }
    }

    return users.map((item) {
      if (item is Map<String, dynamic>) {
        return {
          ...item,
          'name': item['name'] ?? item['username'] ?? item['email'] ?? 'Unknown',
          'status': item['status'] ?? 'active',
        };
      }
      return item;
    }).toList();
  }

  static Future<Map<String, dynamic>> updateUserStatus(String userId, String status) async {
    final response = await ApiClient.put('/admin/users/$userId/status', {
      'status': status,
    });
    return response is Map<String, dynamic> ? response : {'data': response};
  }

  static Future<List> getAllTransactions() async {
    final response = await ApiClient.get('/admin/transactions');
    List transactions = [];
    if (response is List) {
      transactions = response;
    } else if (response is Map<String, dynamic>) {
      if (response['transactions'] is List) {
        transactions = response['transactions'] as List;
      } else if (response['data'] is List) {
        transactions = response['data'] as List;
      }
    }
    return transactions.map((item) {
      if (item is Map<String, dynamic>) {
        return {
          ...item,
          'amount': item['amount'] ?? item['value'] ?? 0,
          'senderName': item['senderName'] ?? item['sender'] ?? 'Unknown',
          'receiverName': item['receiverName'] ?? item['receiver'] ?? 'Unknown',
          'status': item['status'] ?? 'completed',
          'type': item['type'] ?? item['txn_type'] ?? 'transfer',
        };
      }
      return item;
    }).toList();
  }

  static Future<List> getWithdrawalRequests() async {
    final response = await ApiClient.get('/admin/withdrawals');
    if (response is List) {
      return response;
    }
    if (response is Map<String, dynamic>) {
      if (response['withdrawals'] is List) {
        return response['withdrawals'] as List;
      }
      if (response['data'] is List) {
        return response['data'] as List;
      }
    }
    return [];
  }

  static Future<Map<String, dynamic>> approveWithdrawal(String withdrawalId) async {
    final response = await ApiClient.put('/admin/withdrawals/$withdrawalId/approve', {});
    return response is Map<String, dynamic> ? response : {'data': response};
  }

  static Future<Map<String, dynamic>> rejectWithdrawal(String withdrawalId) async {
    final response = await ApiClient.put('/admin/withdrawals/$withdrawalId/reject', {});
    return response is Map<String, dynamic> ? response : {'data': response};
  }

  static Future<Map<String, dynamic>> sendBroadcastMessage(String senderId, String text) async {
    final response = await ApiClient.post('/admin/messages/broadcast', {
      'senderId': senderId,
      'text': text,
    });
    return response is Map<String, dynamic> ? response : {'data': response};
  }
}
