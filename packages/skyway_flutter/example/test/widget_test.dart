import 'package:flutter_test/flutter_test.dart';

import 'package:skyway_flutter_sample_app/main.dart';

void main() {
  testWidgets('HomeScreen shows title and Room Name field', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('SkyWay Sample App'), findsOneWidget);
    expect(find.text('Room Name'), findsOneWidget);
    expect(find.text('Join'), findsOneWidget);
  });
}
