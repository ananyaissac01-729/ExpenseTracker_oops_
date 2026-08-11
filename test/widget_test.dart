// test/widget_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:oops/main.dart';

void main() {
  testWidgets('App loads smoke test', (WidgetTester tester) async {
    // 3. Update this to match:
    await tester.pumpWidget(const OopsApp(isFirebaseReady: false));
    expect(find.text('Oops'), findsNothing);
  });
}