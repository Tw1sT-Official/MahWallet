import 'package:flutter_test/flutter_test.dart';
import 'package:mah_wallet/main.dart';

void main() {
  testWidgets('Mah Wallet launches cleanly', (WidgetTester tester) async {
    await tester.pumpWidget(const MahWalletApp());
    await tester.pumpAndSettle();
    expect(find.text('MAH WALLET'), findsOneWidget);
    expect(find.text('TOTAL BALANCE'), findsOneWidget);
  });
}
