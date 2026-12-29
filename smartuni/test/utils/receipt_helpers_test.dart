import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartuni/utils/receipt_helpers.dart';

void main() {
  group('ReceiptHelpers', () {
    test('uses the server reference, or builds one from the transaction id', () {
      expect(ReceiptHelpers.referenceFor({'reference_no': 'SMU-ABCD1234', 'txn_id': 7}), 'SMU-ABCD1234');
      expect(ReceiptHelpers.referenceFor({'txn_id': 42}), 'TXN-000042');
      expect(ReceiptHelpers.referenceFor({}), '');
    });

    test('labels transactions by category, then by direction', () {
      expect(ReceiptHelpers.categoryLabel({'category': 'feeding'}), 'Feeding');
      expect(ReceiptHelpers.categoryLabel({'category': 'transfer'}), 'Transfer');
      expect(ReceiptHelpers.categoryLabel({'txn_type': 'credit'}), 'Credit');
      expect(ReceiptHelpers.categoryLabel({'txn_type': 'debit'}), 'Payment');
    });

    test('treats a missing status as completed and anything else as failed', () {
      expect(ReceiptHelpers.isSuccessful({}), isTrue);
      expect(ReceiptHelpers.isSuccessful({'status': 'COMPLETED'}), isTrue);
      expect(ReceiptHelpers.isSuccessful({'status': 'failed'}), isFalse);
      expect(ReceiptHelpers.isSuccessful({'status': 'pending'}), isFalse);
    });

    test('shows + for money in and - for money out', () {
      expect(ReceiptHelpers.amountPrefix({'txn_type': 'credit'}), '+');
      expect(ReceiptHelpers.amountPrefix({'txn_type': 'debit'}), '-');
      expect(ReceiptHelpers.amountPrefix({}), '-');
    });

    test('picks the most specific title available', () {
      expect(ReceiptHelpers.titleFor({'counterparty_name': 'Ada', 'description': 'x'}), 'Ada');
      expect(ReceiptHelpers.titleFor({'restaurant_name': 'Mama Put'}), 'Mama Put');
      expect(ReceiptHelpers.titleFor({'description': 'Transfer to Bola'}), 'Transfer to Bola');
      expect(ReceiptHelpers.titleFor({'category': 'feeding'}), 'Feeding');
    });

    test('detailArgs gives the receipt screen everything it shows', () {
      final args = ReceiptHelpers.detailArgs({
        'amount': '1500.00',
        'reference_no': 'SMU-1',
        'txn_type': 'debit',
        'category': 'transfer',
        'description': 'Transfer to Bola',
        'timestamp': '2026-12-01T10:00:00Z',
        'status': 'failed',
      });
      expect(args['amount'], '1500.00');
      expect(args['reference'], 'SMU-1');
      expect(args['recipientName'], 'Transfer to Bola');
      expect(args['status'], 'Failed');
      expect(args['label'], 'Transfer');
      expect(args['date'], '2026-12-01T10:00:00Z');
    });

    test('credits are labelled as accreditation on the receipt', () {
      expect(ReceiptHelpers.detailArgs({'txn_type': 'credit'})['label'], 'Accreditation / Credit');
    });

    test('icons match the kind of transaction', () {
      expect(ReceiptHelpers.iconFor({'txn_type': 'credit'}), Icons.add_circle_outline);
      expect(ReceiptHelpers.iconFor({'category': 'transfer'}), Icons.swap_horiz);
      expect(ReceiptHelpers.iconFor({'category': 'feeding'}), Icons.restaurant);
    });
  });

  group('ReceiptListTile', () {
    Widget host(Widget child) => MaterialApp(home: Scaffold(body: child));

    testWidgets('shows a successful debit with title, reference and amount', (tester) async {
      await tester.pumpWidget(host(ReceiptListTile(
        transaction: const {
          'amount': '800',
          'txn_type': 'debit',
          'category': 'feeding',
          'restaurant_name': 'Mama Put',
          'reference_no': 'SMU-ABC',
        },
        onTap: () {},
      )));

      expect(find.text('Mama Put'), findsOneWidget);
      expect(find.text('Feeding · Ref: SMU-ABC'), findsOneWidget);
      expect(find.text('-₦800.00'), findsOneWidget);
      expect(find.text('Successful'), findsOneWidget);
    });

    testWidgets('shows a failed credit as unsuccessful with a plus sign', (tester) async {
      await tester.pumpWidget(host(ReceiptListTile(
        transaction: const {'amount': 250.5, 'txn_type': 'credit', 'status': 'failed', 'txn_id': 3},
        onTap: () {},
      )));

      expect(find.text('+₦250.50'), findsOneWidget);
      expect(find.text('Unsuccessful'), findsOneWidget);
      expect(find.text('Credit · Ref: TXN-000003'), findsOneWidget);
    });

    testWidgets('calls onTap when tapped', (tester) async {
      var taps = 0;
      await tester.pumpWidget(host(ReceiptListTile(
        transaction: const {'amount': '1', 'description': 'Tap me'},
        onTap: () => taps++,
      )));
      await tester.tap(find.text('Tap me'));
      expect(taps, 1);
    });
  });

  testWidgets('ReceiptCompactCard shows category, title and amount', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SizedBox(
          height: 200,
          child: ReceiptCompactCard(transaction: {
            'amount': '1500',
            'txn_type': 'debit',
            'category': 'transfer',
            'counterparty_name': 'Bola',
          }),
        ),
      ),
    ));

    expect(find.text('Transfer'), findsOneWidget);
    expect(find.text('Bola'), findsOneWidget);
    expect(find.text('-₦1500.00'), findsOneWidget);
    expect(find.byIcon(Icons.swap_horiz), findsOneWidget);
  });
}
