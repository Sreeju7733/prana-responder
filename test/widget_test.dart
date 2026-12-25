import 'package:flutter_test/flutter_test.dart';
import 'package:prana_responder/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const PranaResponderApp(startLoggedIn: false));
    expect(find.text('PRANA Responder'), findsOneWidget);
  });
}
