import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:faydapay_app/main.dart';
import 'package:faydapay_app/services/mock_api_service.dart';

void main() {
  testWidgets('Demo mode shows DEMO banner and demo identity picker',
      (WidgetTester tester) async {
    await tester.pumpWidget(const FaydaPayApp());
    await tester.pump(const Duration(seconds: 2));

    expect(find.text('FaydaPay'), findsOneWidget);
    expect(find.byType(Banner), findsOneWidget);

    await tester.tap(find.text('Login with Fayda ID'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a demo identity'), findsOneWidget);
    expect(find.text('Abebe Bikila'), findsOneWidget);
  });

  test('Mock API: limit = score x 100, debt reduces borrowing power', () async {
    final api = MockApiService(latency: Duration.zero);
    final p = await api.getMyScore('fayda_8822_9911');
    expect(p.score, 680);
    expect(p.limit, 68000);
    expect(p.netBorrowingPower, 56000);
    expect(p.recommendation, 'PRIME_BORROWER');
  });

  test('Mock API: loan disburses to wallet, over-limit loan is declined',
      () async {
    final api = MockApiService(latency: Duration.zero);
    final r = await api.requestLoan('fayda_6644_1100', 5000);
    expect(r.newBalance, 5000);
    expect(await api.getWalletBalance('fayda_6644_1100'), 5000);
    // Dawit: score 350 -> limit 35000, debt 34000 -> power 1000
    expect(() => api.requestLoan('fayda_7755_3322', 5000), throwsException);
  });
}
