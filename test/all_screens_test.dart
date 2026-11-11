import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_alarm/main.dart';

void main() {
  testWidgets('All Option 1 Screens and UI Workflows Work End-to-End', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SmartAlarmApp());
    await tester.pumpAndSettle();

    // 1. Verify Screen 1 Home & Dynamic Active Alarm
    expect(find.text('7:20 AM'), findsNWidgets(2)); // Hero card + first list tile
    expect(find.text('6:20 AM'), findsOneWidget);

    // Toggle first alarm OFF -> Hero card updates dynamically to 6:20 AM
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(find.text('6:20 AM'), findsNWidgets(2));

    // Toggle first alarm back ON
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(find.text('7:20 AM'), findsNWidgets(2));

    // 2. Test Screen 5: Alarm Ringing Preview (Snooze workflow)
    await tester.tap(find.text('RING BELL DEMO'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('DISMISS ALARM'), findsOneWidget);
    await tester.tap(find.text('SNOOZE (10 MIN)'));
    await tester.pumpAndSettle();
    expect(find.text('Alarm snoozed for 10 minutes'), findsOneWidget);

    // 3. Test Screen 2 (Set Alarm) + Screen 4 (Sound Picker)
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('Set Alarm'), findsOneWidget);

    // Change sound from Electric Bell to Ceramic
    await tester.ensureVisible(find.text('Electric Bell'));
    await tester.tap(find.text('Electric Bell'));
    await tester.pumpAndSettle();
    expect(find.text('Alarm Sound Picker'), findsOneWidget);

    await tester.tap(find.text('Ceramic'));
    await tester.pump();
    await tester.tap(find.text('SAVE'));
    await tester.pumpAndSettle();
    expect(find.text('Ceramic'), findsOneWidget);

    // Enter custom label and save new alarm
    await tester.enterText(find.byType(TextField), 'Gym Time');
    await tester.tap(find.text('SAVE ALARM'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('Gym Time'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.textContaining('Gym Time'), findsOneWidget);

    // 4. Test Screen 3: Edit Alarm (Update + Delete)
    await tester.tap(find.textContaining('Gym Time'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Alarm'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Evening Walk');
    await tester.ensureVisible(find.text('SAVE'));
    await tester.tap(find.text('SAVE'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('Evening Walk'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.textContaining('Evening Walk'), findsOneWidget);

    // Delete the newly created alarm
    await tester.tap(find.textContaining('Evening Walk'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('DELETE'));
    await tester.tap(find.text('DELETE'));
    await tester.pumpAndSettle();
    expect(find.text('Delete Alarm'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Evening Walk'), findsNothing);

    // 5. Test Timer Tab (Countdown workflow)
    await tester.tap(find.text('TIMER'));
    await tester.pumpAndSettle();
    expect(find.text('COUNTDOWN TIMER'), findsOneWidget);
    await tester.tap(find.text('1 min'));
    await tester.pump();
    expect(find.text('00 : 01 : 00'), findsOneWidget);

    await tester.tap(find.text('START'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('00 : 00 : 58'), findsOneWidget);
    await tester.tap(find.text('RESET'));
    await tester.pumpAndSettle();

    // 6. Test Stopwatch Tab (Start, Lap, Reset)
    await tester.tap(find.text('STOPWATCH'));
    await tester.pumpAndSettle();
    expect(find.text('PRECISION LAP TIMER'), findsNothing);
    expect(find.text('PRECISION STOPWATCH'), findsOneWidget);

    await tester.tap(find.text('START'));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tap(find.text('LAP'));
    await tester.pump();
    expect(find.text('Lap 1'), findsOneWidget);
    await tester.tap(find.text('RESET'));
    await tester.pumpAndSettle();

    // 7. Test Drawer -> Settings (24-hour toggle) & Profile
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('DEFAULT SNOOZE DURATION'), findsOneWidget);

    await tester.tap(find.text('24-Hour Time Format'));
    await tester.pump();
    await tester.ensureVisible(find.text('SAVE SETTINGS'));
    await tester.tap(find.text('SAVE SETTINGS'));
    await tester.pumpAndSettle();

    // Switch back to Alarm tab and verify 24-hour format (07:20 without AM)
    await tester.tap(find.text('ALARM'));
    await tester.pumpAndSettle();
    expect(find.text('07:20'), findsWidgets);

    // Open Profile screen
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    expect(find.text('Fatima Zulfiqar'), findsOneWidget);
    expect(find.text('FA24-BCS-417'), findsOneWidget);
  });
}
