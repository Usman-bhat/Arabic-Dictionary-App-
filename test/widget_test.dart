import 'package:flutter_test/flutter_test.dart';
import 'package:arabic_dictionary_app/app.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const ArabicDictionaryApp());

    // Verify that the app loads (shows loading screen initially)
    expect(find.text('القاموس العربي'), findsOneWidget);
  });
}
