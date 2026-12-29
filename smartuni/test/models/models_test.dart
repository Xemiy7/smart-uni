import 'package:flutter_test/flutter_test.dart';
import 'package:smartuni/models/qr_model.dart';
import 'package:smartuni/models/transaction_model.dart';

void main() {
  group('TransactionModel', () {
    test('reads the backend field names, including amounts sent as strings', () {
      final txn = TransactionModel.fromJson({
        'txn_id': '12',
        'sender_id': 3,
        'receiver_id': '4',
        'amount': '1500.50',
        'txn_type': 'credit',
        'status': 'failed',
        'timestamp': '2026-12-01T10:00:00.000Z',
      });
      expect(txn.id, 12);
      expect(txn.senderId, 3);
      expect(txn.receiverId, 4);
      expect(txn.amount, 1500.5);
      expect(txn.type, 'credit');
      expect(txn.status, 'failed');
      expect(txn.createdAt, DateTime.utc(2026, 12, 1, 10));
    });

    test('also accepts camelCase names', () {
      final txn = TransactionModel.fromJson({'id': 5, 'senderId': 1, 'receiverId': 2, 'amount': 10, 'createdAt': '2026-01-02'});
      expect([txn.id, txn.senderId, txn.receiverId], [5, 1, 2]);
      expect(txn.createdAt, DateTime(2026, 1, 2));
    });

    test('defaults to a completed debit of 0 when fields are missing or bad', () {
      final txn = TransactionModel.fromJson({'amount': 'abc'});
      expect(txn.amount, 0);
      expect(txn.type, 'debit');
      expect(txn.status, 'completed');
      expect(txn.id, isNull);
    });

    test('survives a round trip through JSON', () {
      final original = TransactionModel(
        id: 9,
        senderId: 1,
        receiverId: 2,
        amount: 99.99,
        type: 'credit',
        status: 'completed',
        createdAt: DateTime.utc(2026, 5, 6, 7, 8),
      );
      final copy = TransactionModel.fromJson(original.toJson());
      expect(copy.id, original.id);
      expect(copy.amount, original.amount);
      expect(copy.type, original.type);
      expect(copy.createdAt, original.createdAt);
    });
  });

  group('QrModel', () {
    test('reads snake_case and camelCase vendor fields', () {
      final a = QrModel.fromJson({'vendor_id': 7, 'vendor_name': 'Mama Put', 'qr': 'abc', 'amount': '500'});
      final b = QrModel.fromJson({'vendorId': '7', 'vendorName': 'Mama Put', 'qrCode': 'abc', 'amount': 500});
      for (final qr in [a, b]) {
        expect(qr.vendorId, '7');
        expect(qr.vendorName, 'Mama Put');
        expect(qr.qrData, 'abc');
        expect(qr.amount, 500);
      }
    });

    test('leaves out missing fields when written back', () {
      expect(const QrModel(qrData: 'x').toJson(), {'qr': 'x'});
      final json = QrModel.fromJson(const QrModel(vendorId: '1', qrData: 'x', amount: 2.5).toJson()).toJson();
      expect(json, {'vendor_id': '1', 'qr': 'x', 'amount': 2.5});
    });

    test('an unreadable amount becomes null rather than 0', () {
      expect(QrModel.fromJson({'qr': 'x', 'amount': 'free'}).amount, isNull);
    });
  });
}
