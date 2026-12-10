import 'package:flutter_bepaid_example/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Example app renders payment controls',
      (WidgetTester tester) async {
    await tester.pumpWidget(const ExampleApp());

    expect(find.text('flutter_bepaid example'), findsOneWidget);
    expect(find.text('Get token & pay with card'), findsOneWidget);
    expect(find.text('Pay with saved card'), findsOneWidget);
    expect(find.text('3-D Secure store key'), findsOneWidget);
    expect(find.text('Test mode'), findsOneWidget);
  });
}
