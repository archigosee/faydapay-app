import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:faydapay_app/models/wallet_transaction.dart';
import 'package:faydapay_app/screens/wallet_screen.dart';
import 'package:faydapay_app/services/faydapay_api.dart';
import 'package:faydapay_app/services/mock_api_service.dart';
import 'package:faydapay_app/utils/format.dart';

class _FailingApi extends MockApiService {
  _FailingApi() : super(latency: Duration.zero);
  @override
  Future<List<WalletTransaction>> getTransactions(String faydaSub) async =>
      throw Exception('Network unreachable');
}

Widget _wrap(FaydaPayApi api, String sub) =>
    MaterialApp(home: WalletScreen(faydaSub: sub, api: api));

void main() {
  test('formatEtb groups thousands and shows santim only when needed', () {
    expect(formatEtb(5000), '5,000 ETB');
    expect(formatEtb(1234567.5), '1,234,567.50 ETB');
    expect(formatEtb(-845.5), '-845.50 ETB');
    expect(formatEtb(0), '0 ETB');
    expect(formatEtb(250, signed: true), '+250 ETB');
  });

  test('Mock history: seeded balance matches, loan adds a transaction', () async {
    final api = MockApiService(latency: Duration.zero);
    // Abebe seeded: 2500 - 845.5 - 100 - 320 - 60 (pending counts)
    expect(await api.getWalletBalance('fayda_8822_9911'), 1174.5);
    expect((await api.getTransactions('fayda_8822_9911')).length, 5);
    await api.requestLoan('fayda_8822_9911', 5000);
    final h = await api.getTransactions('fayda_8822_9911');
    expect(h.length, 6);
    expect(h.last.type, TxType.loanDisbursement);
    expect(await api.getWalletBalance('fayda_8822_9911'), 6174.5);
    // Dawit's failed payment is excluded from balance
    expect(await api.getWalletBalance('fayda_7755_3322'), 550);
  });

  testWidgets('Wallet: empty state for a new identity', (tester) async {
    await tester.pumpWidget(
        _wrap(MockApiService(latency: Duration.zero), 'fayda_6644_1100'));
    await tester.pumpAndSettle();
    expect(find.text('No transactions yet'), findsOneWidget);
    expect(find.text('0 ETB'), findsWidgets);
  });

  testWidgets('Wallet: filter to Loans shows filter empty state', (tester) async {
    await tester.pumpWidget(
        _wrap(MockApiService(latency: Duration.zero), 'fayda_8822_9911'));
    await tester.pumpAndSettle();
    expect(find.text('1,174.50 ETB'), findsOneWidget);
    expect(find.text('Demo Coffee House'), findsOneWidget);
    await tester.tap(find.text('Loans'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing matches this filter'), findsOneWidget);
    await tester.tap(find.text('Show all'));
    await tester.pumpAndSettle();
    expect(find.text('Demo Coffee House'), findsOneWidget);
  });

  testWidgets('Wallet: error state with retry', (tester) async {
    await tester.pumpWidget(_wrap(_FailingApi(), 'fayda_8822_9911'));
    await tester.pumpAndSettle();
    expect(find.text('Could not load your wallet'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });
}
