import 'api_client.dart';

class QrService {
  QrService._();

  static Future<Map<String, dynamic>> generateQR() async {
    final response = await ApiClient.post('/qr/generate', {});
    return response is Map<String, dynamic> ? response : {'data': response};
  }

  static Future<Map<String, dynamic>> payViaQR(String qrData, double amount, String pin) async {
    final response = await ApiClient.post('/qr/pay', {
      'qrData': qrData,
      'amount': amount,
      'pin': pin,
    });
    return response is Map<String, dynamic> ? response : {'data': response};
  }
}
