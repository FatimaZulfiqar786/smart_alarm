import 'package:flutter_test/flutter_test.dart';
import 'package:smart_alarm/main.dart';

void main() {
  testWidgets('Smart Alarm loads with Alarm title and active alarm', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SmartAlarmApp());
    expect(find.text('Alarm'), findsOneWidget);
    expect(find.text('ALARM'), findsOneWidget);
    expect(find.text('TIMER'), findsOneWidget);
    expect(find.text('STOPWATCH'), findsOneWidget);
    expect(find.text('7:20 AM'), findsWidgets);
  });
}
