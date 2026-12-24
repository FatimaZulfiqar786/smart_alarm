// ==============================================================================
// Course: Mobile Application Development (MAD)
// Submitted to: Sir Jamshed Iqbal
// Submitted by: Fatima Zulfiqar
// Registration No: FA24-BCS-417
// Project: Smart Alarm App (Complete Option 1 - Beginner Friendly Code for Viva)
// ==============================================================================

import 'dart:async'; // Used for Countdown Timer and Stopwatch updates
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Used for simple tap feedback on sound picker

void main() {
  runApp(const SmartAlarmApp());
}

// ==============================================================================
// APP THEME COLORS (Kept as simple constants so all screens look consistent)
// ==============================================================================
const Color coral = Color(0xFFFF5268); // Main Coral Pink theme color
const Color bgLight = Color(0xFFF6F8FB); // Soft light background
const Color darkText = Color(0xFF1E293B); // Dark slate text color

// ==============================================================================
// ROOT WIDGET OF THE APPLICATION
// ==============================================================================
class SmartAlarmApp extends StatelessWidget {
  const SmartAlarmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart Alarm',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: bgLight,
        colorScheme: ColorScheme.fromSeed(seedColor: coral, primary: coral),
      ),
      home: const Screen1Home(),
    );
  }
}

// ==============================================================================
// DATA MODELS (Simple classes to store Alarm data & App Settings cleanly)
// ==============================================================================

// Model class representing one Alarm in the list
class AlarmItem {
  final String id;
  int hour24; // 0 to 23 (makes sorting and 12h/24h formatting easy)
  int minute; // 0 to 59
  String label; // Custom name like "Morning Class"
  Set<int> days; // Repeat days: 0 = Mon, 1 = Tue, ..., 6 = Sun
  bool isEnabled; // True = ON, False = OFF
  bool snoozeEnabled; // True = Snooze allowed
  String sound; // Selected alarm tone name

  AlarmItem({
    required this.id,
    required this.hour24,
    required this.minute,
    this.label = 'Alarm',
    Set<int>? days,
    this.isEnabled = true,
    this.snoozeEnabled = true,
    this.sound = 'Jungle Morning',
  }) : days = days ?? {0, 1, 2, 3, 4};

  // Formats time as "7:20 AM" (12-hour) or "07:20" (24-hour)
  String formatTime({bool use24Hour = false}) {
    final m = minute.toString().padLeft(2, '0');
    if (use24Hour) {
      final h = hour24.toString().padLeft(2, '0');
      return '$h:$m';
    }
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final h12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    return '$h12:$m $period';
  }

  // Returns a short readable summary of selected repeat days
  String get daysSummary {
    if (days.length == 7) return 'Every day';
    if (days.isEmpty) return 'Once';
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final sorted = days.toList()..sort();
    if (sorted.length == 5 && sorted.first == 0 && sorted.last == 4) {
      return 'Mon - Fri';
    }
    if (sorted.length == 2 && sorted.contains(5) && sorted.contains(6)) {
      return 'Weekends';
    }
    return sorted.map((i) => names[i]).join(', ');
  }

  // Helper to create a modified copy of this alarm without mutating directly
  AlarmItem copyWith({
    int? hour24,
    int? minute,
    String? label,
    Set<int>? days,
    bool? isEnabled,
    bool? snoozeEnabled,
    String? sound,
  }) {
    return AlarmItem(
      id: id,
      hour24: hour24 ?? this.hour24,
      minute: minute ?? this.minute,
      label: label ?? this.label,
      days: days ?? Set<int>.from(this.days),
      isEnabled: isEnabled ?? this.isEnabled,
      snoozeEnabled: snoozeEnabled ?? this.snoozeEnabled,
      sound: sound ?? this.sound,
    );
  }
}

// Model class storing user preferences controlled from the Settings Screen
class AppSettings {
  int snoozeMinutes; // Default snooze duration (5, 10, or 15 mins)
  bool use24HourFormat; // Toggle between 12-hour AM/PM and 24-hour format
  bool vibrateEnabled; // Toggle vibration when alarm rings
  double alarmVolume; // Volume slider value from 0.0 to 1.0

  AppSettings({
    this.snoozeMinutes = 10,
    this.use24HourFormat = false,
    this.vibrateEnabled = true,
    this.alarmVolume = 0.8,
  });

  AppSettings copy() {
    return AppSettings(
      snoozeMinutes: snoozeMinutes,
      use24HourFormat: use24HourFormat,
      vibrateEnabled: vibrateEnabled,
      alarmVolume: alarmVolume,
    );
  }
}

// ==============================================================================
// SHARED UI HELPERS (Avoids repeating card & day-selector code across screens)
// ==============================================================================

// Reusable white rounded card container used across all screens
Widget buildWhiteCard({
  required Widget child,
  EdgeInsetsGeometry padding = const EdgeInsets.all(18),
}) {
  return Container(
    width: double.infinity,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A000000),
          blurRadius: 10,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    ),
  );
}

// Reusable 7-day pill selector (M T W T F S S) used in Set Alarm & Edit Alarm
Widget buildDaySelector({
  required Set<int> selectedDays,
  required ValueChanged<int> onDayTap,
}) {
  const dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceAround,
    children: List.generate(dayLetters.length, (i) {
      final isSelected = selectedDays.contains(i);
      return GestureDetector(
        onTap: () => onDayTap(i),
        child: CircleAvatar(
          radius: 20,
          backgroundColor: isSelected ? coral : Colors.grey.shade100,
          child: Text(
            dayLetters[i],
            style: TextStyle(
              color: isSelected ? Colors.white : darkText,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      );
    }),
  );
}

// Helper to display a clean confirmation message at the bottom
void showAppMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context).clearSnackBars();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(text),
      backgroundColor: coral,
      duration: const Duration(seconds: 2),
    ),
  );
}

// Helper to play and stop real Android alarm audio via MethodChannel in MainActivity.kt
class AlarmAudio {
  static const MethodChannel _channel = MethodChannel('smart_alarm/audio');

  // Plays the selected alarm tone (loop: true for ringing, loop: false for preview)
  static Future<void> play(
    String sound, {
    double volume = 0.8,
    bool loop = false,
    bool vibrate = false,
  }) async {
    try {
      await _channel.invokeMethod('play', {
        'sound': sound,
        'volume': volume,
        'loop': loop,
        'vibrate': vibrate,
      });
    } catch (_) {
      // Safe fallback during widget tests where Android platform channel is absent
    }
  }

  // Stops any currently playing alarm tone or vibration
  static Future<void> stop() async {
    try {
      await _channel.invokeMethod('stop');
    } catch (_) {
      // Safe fallback during widget tests
    }
  }
}

// ==============================================================================
// SCREEN 1: MAIN HOME DASHBOARD (ALARM, TIMER, STOPWATCH + DRAWER)
// ==============================================================================
class Screen1Home extends StatefulWidget {
  const Screen1Home({super.key});

  @override
  State<Screen1Home> createState() => _Screen1HomeState();
}

class _Screen1HomeState extends State<Screen1Home> {
  // Tab index: 0 = ALARM, 1 = TIMER, 2 = STOPWATCH
  int selectedTab = 0;

  // Global app settings controlled by Screen 6 (Settings)
  AppSettings settings = AppSettings();

  // Sample pre-loaded alarms list
  List<AlarmItem> alarms = [
    AlarmItem(
      id: '1',
      hour24: 7,
      minute: 20,
      label: 'Morning Class',
      days: {0, 1, 2, 3, 4},
      isEnabled: true,
      sound: 'Electric Bell',
    ),
    AlarmItem(
      id: '2',
      hour24: 6,
      minute: 20,
      label: 'Wake Up',
      days: {0, 1, 2, 3, 4, 5, 6},
      isEnabled: true,
      sound: 'Ceramic',
    ),
    AlarmItem(
      id: '3',
      hour24: 5,
      minute: 0,
      label: 'Fajr Prayer',
      days: {0, 1, 2, 3, 4, 5, 6},
      isEnabled: true,
      sound: 'Ocean Breeze',
    ),
    AlarmItem(
      id: '4',
      hour24: 7,
      minute: 0,
      label: 'Weekend Alarm',
      days: {5, 6},
      isEnabled: false,
      sound: 'Jungle Morning',
    ),
  ];

  // ---------------- TIMER VARIABLES ----------------
  int timerPresetSeconds = 300; // Default 5 minutes (300 seconds)
  int timerRemainingSeconds = 300;
  bool isTimerRunning = false;
  Timer? countdownTimer;

  // ---------------- STOPWATCH VARIABLES ----------------
  final Stopwatch stopwatch = Stopwatch();
  Timer? stopwatchUiTimer;
  final List<String> laps = [];

  // ---------------- REAL-TIME CLOCK & ALARM CHECKER ----------------
  DateTime currentTime = DateTime.now();
  Timer? alarmCheckTimer;
  bool isRingingNow = false;
  String lastTriggeredKey = '';
  DateTime? snoozeRingAt;
  AlarmItem? snoozedAlarm;

  @override
  void initState() {
    super.initState();
    currentTime = DateTime.now();
    lastTriggeredKey = '${currentTime.hour}_${currentTime.minute}';
    // Update live clock every 1 second and check if any alarm should ring now
    alarmCheckTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _onClockTick(),
    );
  }

  // Updates real-time clock display and triggers alarms/snooze on exact match
  void _onClockTick() {
    if (!mounted) return;
    final now = DateTime.now();
    setState(() => currentTime = now);

    if (isRingingNow) return;

    // 1. Check if a snoozed alarm has reached its real-time snooze target
    if (snoozeRingAt != null &&
        snoozedAlarm != null &&
        !now.isBefore(snoozeRingAt!)) {
      final target = snoozedAlarm!;
      snoozeRingAt = null;
      snoozedAlarm = null;
      _openRingingPreview(target);
      return;
    }

    // 2. Check all enabled alarms against current real-time hour & minute
    final dayIndex = now.weekday - 1; // 0 = Mon ... 6 = Sun
    final minuteKey = '${now.hour}_${now.minute}';
    if (lastTriggeredKey == minuteKey) return;

    for (final alarm in alarms) {
      final dayMatches = alarm.days.isEmpty || alarm.days.contains(dayIndex);
      if (alarm.isEnabled &&
          alarm.hour24 == now.hour &&
          alarm.minute == now.minute &&
          dayMatches) {
        lastTriggeredKey = minuteKey;
        _openRingingPreview(alarm);
        break;
      }
    }
  }

  // Formats real-time clock & date for the top Hero Card (e.g. 7:42:05 PM • WED, 11 NOV)
  String get liveClockText {
    final m = currentTime.minute.toString().padLeft(2, '0');
    final s = currentTime.second.toString().padLeft(2, '0');
    final timeStr = settings.use24HourFormat
        ? '${currentTime.hour.toString().padLeft(2, '0')}:$m:$s'
        : '${currentTime.hour % 12 == 0 ? 12 : currentTime.hour % 12}:$m:$s ${currentTime.hour >= 12 ? 'PM' : 'AM'}';
    const weekdays = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    const months = [
      'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
      'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC',
    ];
    final w = weekdays[currentTime.weekday - 1];
    final mon = months[currentTime.month - 1];
    return '$timeStr • $w, ${currentTime.day} $mon ${currentTime.year}';
  }

  @override
  void dispose() {
    // Always cancel active timers when the screen closes to prevent memory leaks
    alarmCheckTimer?.cancel();
    countdownTimer?.cancel();
    stopwatchUiTimer?.cancel();
    AlarmAudio.stop();
    super.dispose();
  }

  // Returns the first enabled alarm to display in the top Hero Card (or null)
  AlarmItem? get nextActiveAlarm {
    for (final alarm in alarms) {
      if (alarm.isEnabled) return alarm;
    }
    return null;
  }

  // Returns the dynamic AppBar title matching the selected tab
  String get currentTitle {
    if (selectedTab == 1) return 'Timer';
    if (selectedTab == 2) return 'Stopwatch';
    return 'Alarm';
  }

  // Opens Screen 6 (Settings) and applies changes when user returns
  Future<void> _openSettings() async {
    final updated = await Navigator.push<AppSettings>(
      context,
      MaterialPageRoute(
        builder: (_) => Screen6Settings(currentSettings: settings),
      ),
    );
    if (updated != null) {
      setState(() => settings = updated);
    }
  }

  // Opens Screen 7 (Profile) showing student info and live alarm summary
  void _openProfile() {
    final activeCount = alarms.where((a) => a.isEnabled).length;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Screen7Profile(
          totalAlarms: alarms.length,
          activeAlarms: activeCount,
          snoozeMinutes: settings.snoozeMinutes,
        ),
      ),
    );
  }

  // Opens Screen 5 (Alarm Ringing Demo) for testing Snooze & Dismiss workflow
  Future<void> _openRingingPreview(AlarmItem alarm) async {
    if (isRingingNow) return;
    isRingingNow = true;
    final action = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => Screen5Ringing(
          alarm: alarm,
          settings: settings,
        ),
      ),
    );
    isRingingNow = false;
    AlarmAudio.stop();
    if (!mounted) return;
    if (action == 'snooze') {
      snoozeRingAt = DateTime.now().add(Duration(minutes: settings.snoozeMinutes));
      snoozedAlarm = alarm;
      showAppMessage(
        context,
        'Alarm snoozed for ${settings.snoozeMinutes} minutes',
      );
    } else if (action == 'dismiss') {
      snoozeRingAt = null;
      snoozedAlarm = null;
      showAppMessage(context, 'Alarm dismissed');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgLight,

      // 1. TOP APP BAR
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          currentTitle,
          style: const TextStyle(color: darkText, fontWeight: FontWeight.bold),
        ),
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu, color: darkText),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        actions: [
          // Quick button to view Profile screen
          IconButton(
            icon: const Icon(Icons.person_outline, color: darkText, size: 26),
            tooltip: 'Profile',
            onPressed: _openProfile,
          ),
          const SizedBox(width: 6),
        ],
      ),

      // 2. NAVIGATION DRAWER (Every item works and navigates properly)
      drawer: Drawer(
        backgroundColor: coral,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.all(24),
                child: Row(
                  children: [
                    Icon(Icons.alarm, color: Colors.white, size: 32),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Smart Alarm',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(color: Colors.white24),

              // Scrollable Drawer items connected to tabs and screens
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _drawerItem(
                      icon: Icons.dashboard_outlined,
                      title: 'Dashboard',
                      isSelected: selectedTab == 0,
                      onTap: () => setState(() => selectedTab = 0),
                    ),
                    _drawerItem(
                      icon: Icons.alarm_outlined,
                      title: 'Alarms',
                      isSelected: selectedTab == 0,
                      onTap: () => setState(() => selectedTab = 0),
                    ),
                    _drawerItem(
                      icon: Icons.hourglass_empty,
                      title: 'Timer',
                      isSelected: selectedTab == 1,
                      onTap: () => setState(() => selectedTab = 1),
                    ),
                    _drawerItem(
                      icon: Icons.timer_outlined,
                      title: 'Stopwatch',
                      isSelected: selectedTab == 2,
                      onTap: () => setState(() => selectedTab = 2),
                    ),
                    _drawerItem(
                      icon: Icons.settings_outlined,
                      title: 'Settings',
                      isSelected: false,
                      onTap: _openSettings,
                    ),
                    _drawerItem(
                      icon: Icons.person_outline,
                      title: 'Profile',
                      isSelected: false,
                      onTap: _openProfile,
                    ),
                  ],
                ),
              ),

              const Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Fatima Zulfiqar • FA24-BCS-417',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),

      // 3. MAIN BODY (Top Segmented Tabs + Selected Tab Content)
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Column(
            children: [
              // SEGMENTED TABS: ALARM | TIMER | STOPWATCH
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(25),
                ),
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    _buildTabButton('ALARM', 0),
                    _buildTabButton('TIMER', 1),
                    _buildTabButton('STOPWATCH', 2),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // SHOW THE ACTIVE TAB CONTENT
              Expanded(
                child: selectedTab == 0
                    ? _buildAlarmTab()
                    : selectedTab == 1
                        ? _buildTimerTab()
                        : _buildStopwatchTab(),
              ),
            ],
          ),
        ),
      ),

      // 4. FLOATING ACTION BUTTON (+) -> Shown only on Alarm tab to add new alarm
      floatingActionButton: selectedTab == 0
          ? FloatingActionButton(
              backgroundColor: coral,
              shape: const CircleBorder(),
              elevation: 4,
              onPressed: () async {
                final newAlarm = await Navigator.push<AlarmItem>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => Screen2Set(settings: settings),
                  ),
                );
                if (newAlarm != null && context.mounted) {
                  setState(() => alarms.insert(0, newAlarm));
                  showAppMessage(
                    context,
                    'Alarm set for ${newAlarm.formatTime(use24Hour: settings.use24HourFormat)}',
                  );
                }
              },
              child: const Icon(Icons.add, color: Colors.white, size: 30),
            )
          : null,
    );
  }

  // ============================================================================
  // TAB 0: ALARM DASHBOARD (Dynamic Active Alarm Card + Saved Alarms List)
  // ============================================================================
  Widget _buildAlarmTab() {
    final active = nextActiveAlarm;

    return Column(
      children: [
        // TOP HERO CARD: Shows Live Real-Time Clock + Next Enabled Alarm Bell
        buildWhiteCard(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
          child: Column(
            children: [
              // Live Real-Time Clock & Date Pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: bgLight,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.access_time, size: 15, color: coral),
                    const SizedBox(width: 6),
                    Text(
                      liveClockText,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: darkText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Alarm Bell Icon inside soft circular badge
              CircleAvatar(
                radius: 30,
                backgroundColor: active != null
                    ? const Color(0x1AFF5268)
                    : Colors.grey.shade100,
                child: Icon(
                  active != null
                      ? Icons.notifications_active
                      : Icons.notifications_off_outlined,
                  size: 34,
                  color: active != null ? coral : Colors.grey.shade400,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                active != null
                    ? active.formatTime(use24Hour: settings.use24HourFormat)
                    : 'No Active Alarm',
                style: TextStyle(
                  fontSize: active != null ? 38 : 24,
                  fontWeight: FontWeight.bold,
                  color: active != null ? coral : Colors.grey.shade500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                active != null
                    ? '${active.label.toUpperCase()} • ${active.daysSummary.toUpperCase()} • ${active.sound.toUpperCase()}'
                    : 'Turn on a switch or tap + to add an alarm',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 11,
                  letterSpacing: 0.4,
                ),
              ),
              // Test Ring button lets user demonstrate the Ringing/Snooze/Dismiss screen
              if (active != null) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: coral,
                    side: const BorderSide(color: coral),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: () => _openRingingPreview(active),
                  icon: const Icon(Icons.notifications_active_outlined, size: 18),
                  label: const Text(
                    'RING BELL DEMO',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // SAVED ALARMS LIST (Or empty message if all alarms were deleted)
        Expanded(
          child: buildWhiteCard(
            padding: EdgeInsets.zero,
            child: alarms.isEmpty
                ? const Center(
                    child: Text(
                      'No alarms saved yet.\nTap + to create one!',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey, fontSize: 15),
                    ),
                  )
                : ListView.separated(
                    itemCount: alarms.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final alarm = alarms[index];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 6,
                        ),
                        title: Text(
                          alarm.formatTime(
                            use24Hour: settings.use24HourFormat,
                          ),
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: alarm.isEnabled ? coral : Colors.grey.shade400,
                          ),
                        ),
                        subtitle: Text(
                          '${alarm.label} • ${alarm.daysSummary} • ${alarm.sound}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                        trailing: Switch(
                          value: alarm.isEnabled,
                          activeColor: coral,
                          onChanged: (val) {
                            setState(() => alarm.isEnabled = val);
                          },
                        ),
                        onTap: () async {
                          // Open Screen 3 (Edit Alarm) and handle 'delete' or updated AlarmItem
                          final result = await Navigator.push<dynamic>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => Screen3Edit(
                                alarm: alarm,
                                settings: settings,
                              ),
                            ),
                          );
                          if (!context.mounted) return;
                          if (result == 'delete') {
                            setState(() => alarms.removeAt(index));
                            showAppMessage(context, 'Alarm deleted');
                          } else if (result is AlarmItem) {
                            setState(() => alarms[index] = result);
                            showAppMessage(
                              context,
                              'Alarm updated to ${result.formatTime(use24Hour: settings.use24HourFormat)}',
                            );
                          }
                        },
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }

  // ============================================================================
  // TAB 1: WORKING COUNTDOWN TIMER
  // ============================================================================
  Widget _buildTimerTab() {
    final h = (timerRemainingSeconds ~/ 3600).toString().padLeft(2, '0');
    final m = ((timerRemainingSeconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (timerRemainingSeconds % 60).toString().padLeft(2, '0');

    return SingleChildScrollView(
      child: Column(
        children: [
          // Countdown Clock Card
          buildWhiteCard(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
            child: Column(
              children: [
                const Icon(Icons.hourglass_bottom, size: 48, color: coral),
                const SizedBox(height: 12),
                Text(
                  '$h : $m : $s',
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    color: darkText,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'COUNTDOWN TIMER',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 20),

                // Quick +1 / -1 minute adjustment buttons (active when paused)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton(
                      onPressed: isTimerRunning
                          ? null
                          : () {
                              setState(() {
                                if (timerPresetSeconds > 60) {
                                  timerPresetSeconds -= 60;
                                  timerRemainingSeconds = timerPresetSeconds;
                                }
                              });
                            },
                      child: const Text('-1 min'),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton(
                      onPressed: isTimerRunning
                          ? null
                          : () {
                              setState(() {
                                timerPresetSeconds += 60;
                                timerRemainingSeconds = timerPresetSeconds;
                              });
                            },
                      child: const Text('+1 min'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Quick Preset Chips (1m, 5m, 10m, 15m)
          buildWhiteCard(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
            child: Column(
              children: [
                const Text(
                  'QUICK PRESETS',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  children: [1, 5, 10, 15].map((mins) {
                    final secs = mins * 60;
                    final isCurrent = timerPresetSeconds == secs;
                    return ChoiceChip(
                      label: Text('$mins min'),
                      selected: isCurrent,
                      selectedColor: coral,
                      labelStyle: TextStyle(
                        color: isCurrent ? Colors.white : darkText,
                        fontWeight: FontWeight.bold,
                      ),
                      onSelected: isTimerRunning
                          ? null
                          : (_) {
                              setState(() {
                                timerPresetSeconds = secs;
                                timerRemainingSeconds = secs;
                              });
                            },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Start/Pause & Reset Action Buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: coral,
                    minimumSize: const Size(0, 52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                  ),
                  onPressed: _toggleTimer,
                  child: Text(
                    isTimerRunning ? 'PAUSE' : 'START',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: darkText,
                    minimumSize: const Size(0, 52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                  ),
                  onPressed: _resetTimer,
                  child: const Text(
                    'RESET',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Starts or pauses the 1-second countdown timer
  void _toggleTimer() {
    if (isTimerRunning) {
      countdownTimer?.cancel();
      setState(() => isTimerRunning = false);
      return;
    }
    if (timerRemainingSeconds <= 0) {
      timerRemainingSeconds = timerPresetSeconds;
    }
    setState(() => isTimerRunning = true);
    countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (timerRemainingSeconds > 1) {
        setState(() => timerRemainingSeconds--);
      } else {
        timer.cancel();
        setState(() {
          timerRemainingSeconds = 0;
          isTimerRunning = false;
        });
        // Play countdown completion alarm sound and show popup
        AlarmAudio.play(
          'Electric Bell',
          volume: settings.alarmVolume,
          loop: true,
          vibrate: settings.vibrateEnabled,
        );
        showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text("Time's Up!"),
            content: const Text('Your countdown timer has finished.'),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: coral),
                onPressed: () {
                  AlarmAudio.stop();
                  Navigator.pop(ctx);
                  _resetTimer();
                },
                child: const Text('OK', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ).then((_) => AlarmAudio.stop());
      }
    });
  }

  // Stops and resets the countdown timer back to selected preset
  void _resetTimer() {
    countdownTimer?.cancel();
    setState(() {
      isTimerRunning = false;
      timerRemainingSeconds = timerPresetSeconds;
    });
  }

  // ============================================================================
  // TAB 2: WORKING STOPWATCH WITH LAPS
  // ============================================================================
  Widget _buildStopwatchTab() {
    final formatted = _formatStopwatch(stopwatch.elapsed);

    return Column(
      children: [
        // Elapsed Time Card
        buildWhiteCard(
          padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
          child: Column(
            children: [
              Text(
                formatted,
                style: const TextStyle(
                  fontSize: 42,
                  fontWeight: FontWeight.bold,
                  color: coral,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'PRECISION STOPWATCH',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                  letterSpacing: 1,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Controls: START/PAUSE, LAP, RESET
        Row(
          children: [
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: coral,
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                onPressed: _toggleStopwatch,
                child: Text(
                  stopwatch.isRunning ? 'PAUSE' : 'START',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: darkText,
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                onPressed: stopwatch.isRunning
                    ? () {
                        setState(() {
                          laps.insert(0, _formatStopwatch(stopwatch.elapsed));
                        });
                      }
                    : null,
                child: const Text(
                  'LAP',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: darkText,
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                onPressed: _resetStopwatch,
                child: const Text(
                  'RESET',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Recorded Laps List
        Expanded(
          child: buildWhiteCard(
            padding: EdgeInsets.zero,
            child: laps.isEmpty
                ? const Center(
                    child: Text(
                      'Tap START then LAP to record lap times.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.separated(
                    itemCount: laps.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      return ListTile(
                        title: Text(
                          'Lap ${laps.length - index}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        trailing: Text(
                          laps[index],
                          style: const TextStyle(
                            color: coral,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }

  // Starts or pauses the stopwatch and updates UI every 30 milliseconds
  void _toggleStopwatch() {
    if (stopwatch.isRunning) {
      stopwatch.stop();
      stopwatchUiTimer?.cancel();
      setState(() {});
    } else {
      stopwatch.start();
      stopwatchUiTimer = Timer.periodic(const Duration(milliseconds: 30), (_) {
        if (mounted) setState(() {});
      });
      setState(() {});
    }
  }

  // Stops stopwatch, resets time to 00:00.00, and clears all laps
  void _resetStopwatch() {
    stopwatch.stop();
    stopwatch.reset();
    stopwatchUiTimer?.cancel();
    setState(() => laps.clear());
  }

  // Formats Duration into MM : SS . CC
  String _formatStopwatch(Duration d) {
    final mins = d.inMinutes.toString().padLeft(2, '0');
    final secs = (d.inSeconds % 60).toString().padLeft(2, '0');
    final cs = ((d.inMilliseconds % 1000) ~/ 10).toString().padLeft(2, '0');
    return '$mins : $secs . $cs';
  }

  // Helper widget for the top segmented tabs (ALARM, TIMER, STOPWATCH)
  Widget _buildTabButton(String title, int index) {
    final isSelected = selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          ScaffoldMessenger.of(context).clearSnackBars();
          setState(() => selectedTab = index);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? coral : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Center(
            child: Text(
              title,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.grey,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Helper widget for Navigation Drawer list tiles
  Widget _drawerItem({
    required IconData icon,
    required String title,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: isSelected ? Colors.white : Colors.white70),
      title: Text(
        title,
        style: TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      tileColor: isSelected ? Colors.white12 : null,
      onTap: () {
        Navigator.pop(context); // Close the drawer first
        onTap(); // Then perform the selected navigation action
      },
    );
  }
}

// ==============================================================================
// SCREEN 2: SET ALARM SCREEN (CREATE A NEW ALARM)
// ==============================================================================
class Screen2Set extends StatefulWidget {
  final AppSettings settings;
  const Screen2Set({super.key, required this.settings});

  @override
  State<Screen2Set> createState() => _Screen2SetState();
}

class _Screen2SetState extends State<Screen2Set> {
  // Default to 1 minute ahead of current real time so user can test live ringing easily
  late TimeOfDay pickedTime;

  // Label controller for alarm name input
  final TextEditingController labelController = TextEditingController(
    text: 'Morning Alarm',
  );

  // Selected repeat days (default Every day)
  Set<int> selectedDays = {0, 1, 2, 3, 4, 5, 6};

  // Snooze switch and Alarm Sound selection (default classic Alarm Bell)
  bool snoozeEnabled = true;
  String selectedSound = 'Electric Bell';

  @override
  void initState() {
    super.initState();
    final nextMin = DateTime.now().add(const Duration(minutes: 1));
    pickedTime = TimeOfDay(hour: nextMin.hour, minute: nextMin.minute);
  }

  @override
  void dispose() {
    labelController.dispose();
    super.dispose();
  }

  // Formats TimeOfDay nicely using current 12h/24h setting
  String get formattedTime {
    final temp = AlarmItem(
      id: 'temp',
      hour24: pickedTime.hour,
      minute: pickedTime.minute,
    );
    return temp.formatTime(use24Hour: widget.settings.use24HourFormat);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: darkText),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Set Alarm',
          style: TextStyle(color: darkText, fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // 1. TIME PICKER CARD (Tap to open Material TimePicker)
              GestureDetector(
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: pickedTime,
                  );
                  if (picked != null) {
                    setState(() => pickedTime = picked);
                  }
                },
                child: buildWhiteCard(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Text(
                        formattedTime,
                        style: const TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
                          color: coral,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Tap to change time',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 2. ALARM LABEL CARD
              buildWhiteCard(
                child: TextField(
                  controller: labelController,
                  decoration: const InputDecoration(
                    labelText: 'Alarm Label',
                    hintText: 'e.g. Morning Class, Study, Gym',
                    prefixIcon: Icon(Icons.label_outline, color: coral),
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 3. REPEAT DAYS SELECTOR CARD
              buildWhiteCard(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                child: Column(
                  children: [
                    const Text(
                      'REPEAT DAYS',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 12),
                    buildDaySelector(
                      selectedDays: selectedDays,
                      onDayTap: (i) {
                        setState(() {
                          if (selectedDays.contains(i)) {
                            selectedDays.remove(i);
                          } else {
                            selectedDays.add(i);
                          }
                        });
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 4. SNOOZE AND SOUND PICKER CARD
              buildWhiteCard(
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'SNOOZE (${widget.settings.snoozeMinutes} mins)',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Switch(
                          value: snoozeEnabled,
                          activeColor: coral,
                          onChanged: (v) => setState(() => snoozeEnabled = v),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'ALARM SOUND',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        selectedSound,
                        style: const TextStyle(
                          color: coral,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.arrow_forward_ios,
                        size: 16,
                        color: Colors.grey,
                      ),
                      onTap: () async {
                        final result = await Navigator.push<String>(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                Screen4Sound(currentSound: selectedSound),
                          ),
                        );
                        if (result != null) {
                          setState(() => selectedSound = result);
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),

      // 5. SAVE ALARM BUTTON (Always visible at bottom)
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: coral,
              minimumSize: const Size(double.infinity, 54),
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(27),
              ),
            ),
            onPressed: () {
              final label = labelController.text.trim().isEmpty
                  ? 'Alarm'
                  : labelController.text.trim();
              final created = AlarmItem(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                hour24: pickedTime.hour,
                minute: pickedTime.minute,
                label: label,
                days: Set<int>.from(selectedDays),
                isEnabled: true,
                snoozeEnabled: snoozeEnabled,
                sound: selectedSound,
              );
              Navigator.pop(context, created);
            },
            child: const Text(
              'SAVE ALARM',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ==============================================================================
// SCREEN 3: EDIT ALARM SCREEN (MODIFY OR DELETE AN EXISTING ALARM)
// ==============================================================================
class Screen3Edit extends StatefulWidget {
  final AlarmItem alarm;
  final AppSettings settings;

  const Screen3Edit({
    super.key,
    required this.alarm,
    required this.settings,
  });

  @override
  State<Screen3Edit> createState() => _Screen3EditState();
}

class _Screen3EditState extends State<Screen3Edit> {
  late TimeOfDay pickedTime;
  late TextEditingController labelController;
  late Set<int> selectedDays;
  late bool snoozeEnabled;
  late String selectedSound;

  @override
  void initState() {
    super.initState();
    // Pre-fill all controls with the selected alarm's existing data
    pickedTime = TimeOfDay(
      hour: widget.alarm.hour24,
      minute: widget.alarm.minute,
    );
    labelController = TextEditingController(text: widget.alarm.label);
    selectedDays = Set<int>.from(widget.alarm.days);
    snoozeEnabled = widget.alarm.snoozeEnabled;
    selectedSound = widget.alarm.sound;
  }

  @override
  void dispose() {
    labelController.dispose();
    super.dispose();
  }

  // Shows confirmation dialog before deleting an alarm
  void _confirmDelete() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Alarm'),
        content: const Text('Are you sure you want to delete this alarm?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: coral),
            onPressed: () {
              Navigator.pop(ctx); // Close dialog
              Navigator.pop(context, 'delete'); // Return delete signal
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final previewTime = AlarmItem(
      id: 'preview',
      hour24: pickedTime.hour,
      minute: pickedTime.minute,
    ).formatTime(use24Hour: widget.settings.use24HourFormat);

    return Scaffold(
      backgroundColor: bgLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: darkText),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Edit Alarm',
          style: TextStyle(color: darkText, fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // 1. EDIT TIME CARD
              GestureDetector(
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: pickedTime,
                  );
                  if (picked != null) {
                    setState(() => pickedTime = picked);
                  }
                },
                child: buildWhiteCard(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Text(
                        previewTime,
                        style: const TextStyle(
                          fontSize: 42,
                          fontWeight: FontWeight.bold,
                          color: coral,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Tap to edit time',
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 2. EDIT LABEL CARD
              buildWhiteCard(
                child: TextField(
                  controller: labelController,
                  decoration: const InputDecoration(
                    labelText: 'Alarm Label',
                    prefixIcon: Icon(Icons.label_outline, color: coral),
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 3. EDIT REPEAT DAYS CARD
              buildWhiteCard(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                child: Column(
                  children: [
                    const Text(
                      'REPEAT DAYS',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 12),
                    buildDaySelector(
                      selectedDays: selectedDays,
                      onDayTap: (i) {
                        setState(() {
                          if (selectedDays.contains(i)) {
                            selectedDays.remove(i);
                          } else {
                            selectedDays.add(i);
                          }
                        });
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 4. EDIT SNOOZE AND SOUND CARD
              buildWhiteCard(
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'SNOOZE (${widget.settings.snoozeMinutes} mins)',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Switch(
                          value: snoozeEnabled,
                          activeColor: coral,
                          onChanged: (v) => setState(() => snoozeEnabled = v),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'ALARM SOUND',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        selectedSound,
                        style: const TextStyle(
                          color: coral,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.arrow_forward_ios,
                        size: 16,
                        color: Colors.grey,
                      ),
                      onTap: () async {
                        final result = await Navigator.push<String>(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                Screen4Sound(currentSound: selectedSound),
                          ),
                        );
                        if (result != null) {
                          setState(() => selectedSound = result);
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),

      // 5. BOTTOM 3 ACTION BUTTONS: CANCEL, DELETE, SAVE (Always visible)
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: darkText,
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'CANCEL',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: darkText,
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  onPressed: _confirmDelete,
                  child: const Text(
                    'DELETE',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: coral,
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  onPressed: () {
                    final label = labelController.text.trim().isEmpty
                        ? 'Alarm'
                        : labelController.text.trim();
                    final updated = widget.alarm.copyWith(
                      hour24: pickedTime.hour,
                      minute: pickedTime.minute,
                      label: label,
                      days: Set<int>.from(selectedDays),
                      snoozeEnabled: snoozeEnabled,
                      sound: selectedSound,
                    );
                    Navigator.pop(context, updated);
                  },
                  child: const Text(
                    'SAVE',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==============================================================================
// SCREEN 4: ALARM SOUND PICKER SCREEN (TONE SELECTION)
// ==============================================================================
class Screen4Sound extends StatefulWidget {
  final String currentSound;
  const Screen4Sound({super.key, required this.currentSound});

  @override
  State<Screen4Sound> createState() => _Screen4SoundState();
}

class _Screen4SoundState extends State<Screen4Sound> {
  // List of 5 alarm tones with friendly descriptions
  final List<Map<String, String>> sounds = const [
    {'name': 'Jungle Morning', 'desc': 'Gentle birds and morning breeze'},
    {'name': 'Ceramic', 'desc': 'Soft melodic chime notes'},
    {'name': 'Rooster Crow', 'desc': 'Classic morning wakeup call'},
    {'name': 'Ocean Breeze', 'desc': 'Calm rhythmic ocean waves'},
    {'name': 'Electric Bell', 'desc': 'Crisp digital alarm bell'},
  ];

  late String chosen;

  @override
  void initState() {
    super.initState();
    chosen = widget.currentSound;
  }

  @override
  void dispose() {
    // Stop preview tone if user exits the screen
    AlarmAudio.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: darkText),
          onPressed: () {
            AlarmAudio.stop();
            ScaffoldMessenger.of(context).clearSnackBars();
            Navigator.pop(context); // Back cancels changes
          },
        ),
        title: const Text(
          'Alarm Sound Picker',
          style: TextStyle(color: darkText, fontWeight: FontWeight.bold),
        ),
        actions: [
          TextButton(
            onPressed: () {
              AlarmAudio.stop();
              ScaffoldMessenger.of(context).clearSnackBars();
              Navigator.pop(context, chosen);
            },
            child: const Text(
              'SAVE',
              style: TextStyle(
                color: coral,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: buildWhiteCard(
            padding: EdgeInsets.zero,
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: sounds.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final name = sounds[i]['name']!;
                final desc = sounds[i]['desc']!;
                final isSelected = chosen == name;
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 6,
                  ),
                  leading: CircleAvatar(
                    backgroundColor: isSelected ? coral : Colors.grey.shade100,
                    child: Icon(
                      isSelected ? Icons.volume_up : Icons.music_note,
                      color: isSelected ? Colors.white : Colors.grey,
                    ),
                  ),
                  title: Text(
                    name,
                    style: TextStyle(
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected ? coral : darkText,
                      fontSize: 16,
                    ),
                  ),
                  subtitle: Text(desc, style: const TextStyle(fontSize: 12)),
                  trailing: isSelected
                      ? const Icon(Icons.check_circle, color: coral)
                      : null,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => chosen = name);
                    AlarmAudio.play(name); // Play actual audio preview on device
                    showAppMessage(context, 'Previewing tone: $name');
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

// ==============================================================================
// SCREEN 5: ALARM RINGING SCREEN (SNOOZE & DISMISS WORKFLOW DEMO)
// ==============================================================================
class Screen5Ringing extends StatefulWidget {
  final AlarmItem alarm;
  final AppSettings settings;

  const Screen5Ringing({
    super.key,
    required this.alarm,
    required this.settings,
  });

  @override
  State<Screen5Ringing> createState() => _Screen5RingingState();
}

class _Screen5RingingState extends State<Screen5Ringing> {
  Timer? bellShakeTimer;
  bool bellTiltLeft = false;

  @override
  void initState() {
    super.initState();
    // Animate the ringing bell icon left & right every 140ms
    bellShakeTimer = Timer.periodic(const Duration(milliseconds: 140), (_) {
      if (mounted) {
        setState(() => bellTiltLeft = !bellTiltLeft);
      }
    });
    // Start looping the selected alarm tone & optional vibration when ringing opens
    AlarmAudio.play(
      widget.alarm.sound,
      volume: widget.settings.alarmVolume,
      loop: true,
      vibrate: widget.settings.vibrateEnabled,
    );
  }

  @override
  void dispose() {
    // Ensure animation timer & sound stop immediately on exit
    bellShakeTimer?.cancel();
    AlarmAudio.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final volPercent = (widget.settings.alarmVolume * 100).round();

    return Scaffold(
      backgroundColor: coral,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(height: 16),

              // Center Ringing Bell Animation, Time & Details
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: const BoxDecoration(
                      color: Colors.white24,
                      shape: BoxShape.circle,
                    ),
                    child: AnimatedRotation(
                      turns: bellTiltLeft ? -0.05 : 0.05,
                      duration: const Duration(milliseconds: 120),
                      child: const Icon(
                        Icons.notifications_active,
                        size: 76,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    widget.alarm.formatTime(
                      use24Hour: widget.settings.use24HourFormat,
                    ),
                    style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.alarm.label,
                    style: const TextStyle(
                      fontSize: 22,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Tone: ${widget.alarm.sound} • Vol $volPercent% • ${widget.settings.vibrateEnabled ? "Vibrate ON" : "Vibrate OFF"}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),

              // Bottom Snooze & Dismiss Buttons
              Column(
                children: [
                  if (widget.alarm.snoozeEnabled) ...[
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: coral,
                        minimumSize: const Size(double.infinity, 54),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(27),
                        ),
                      ),
                      onPressed: () {
                        AlarmAudio.stop();
                        Navigator.pop(context, 'snooze');
                      },
                      icon: const Icon(Icons.snooze),
                      label: Text(
                        'SNOOZE (${widget.settings.snoozeMinutes} MIN)',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white, width: 2),
                      minimumSize: const Size(double.infinity, 54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(27),
                      ),
                    ),
                    onPressed: () {
                      AlarmAudio.stop();
                      Navigator.pop(context, 'dismiss');
                    },
                    icon: const Icon(Icons.alarm_off),
                    label: const Text(
                      'DISMISS ALARM',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==============================================================================
// SCREEN 6: SETTINGS SCREEN (SNOOZE DURATION, 24H FORMAT, VIBRATE, VOLUME)
// ==============================================================================
class Screen6Settings extends StatefulWidget {
  final AppSettings currentSettings;
  const Screen6Settings({super.key, required this.currentSettings});

  @override
  State<Screen6Settings> createState() => _Screen6SettingsState();
}

class _Screen6SettingsState extends State<Screen6Settings> {
  late AppSettings editable;

  @override
  void initState() {
    super.initState();
    editable = widget.currentSettings.copy();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: darkText),
          onPressed: () => Navigator.pop(context, editable),
        ),
        title: const Text(
          'Settings',
          style: TextStyle(color: darkText, fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // 1. Default Snooze Duration Selector
              buildWhiteCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'DEFAULT SNOOZE DURATION',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      children: [5, 10, 15].map((mins) {
                        final selected = editable.snoozeMinutes == mins;
                        return ChoiceChip(
                          label: Text('$mins mins'),
                          selected: selected,
                          selectedColor: coral,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : darkText,
                            fontWeight: FontWeight.bold,
                          ),
                          onSelected: (_) {
                            setState(() => editable.snoozeMinutes = mins);
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 2. Time Format & Vibration Toggles
              buildWhiteCard(
                child: Column(
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        '24-Hour Time Format',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: const Text('Show times like 14:30 instead of 2:30 PM'),
                      value: editable.use24HourFormat,
                      activeColor: coral,
                      onChanged: (v) {
                        setState(() => editable.use24HourFormat = v);
                      },
                    ),
                    const Divider(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Vibrate on Alarm',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: const Text('Vibrate device when alarm rings'),
                      value: editable.vibrateEnabled,
                      activeColor: coral,
                      onChanged: (v) {
                        setState(() => editable.vibrateEnabled = v);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 3. Alarm Volume Slider
              buildWhiteCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'ALARM VOLUME',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey,
                          ),
                        ),
                        Text(
                          '${(editable.alarmVolume * 100).round()}%',
                          style: const TextStyle(
                            color: coral,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: editable.alarmVolume,
                      activeColor: coral,
                      onChanged: (v) {
                        setState(() => editable.alarmVolume = v);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // 4. Save Settings Button
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: coral,
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26),
                  ),
                ),
                onPressed: () => Navigator.pop(context, editable),
                child: const Text(
                  'SAVE SETTINGS',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==============================================================================
// SCREEN 7: PROFILE SCREEN (STUDENT VIVA INFO & LIVE APP SUMMARY)
// ==============================================================================
class Screen7Profile extends StatelessWidget {
  final int totalAlarms;
  final int activeAlarms;
  final int snoozeMinutes;

  const Screen7Profile({
    super.key,
    required this.totalAlarms,
    required this.activeAlarms,
    required this.snoozeMinutes,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: darkText),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Profile',
          style: TextStyle(color: darkText, fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // Student Identity Card
              buildWhiteCard(
                padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
                child: const Column(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: coral,
                      child: Icon(Icons.person, size: 42, color: Colors.white),
                    ),
                    SizedBox(height: 14),
                    Text(
                      'Fatima Zulfiqar',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: darkText,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'FA24-BCS-417',
                      style: TextStyle(
                        fontSize: 14,
                        color: coral,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Mobile Application Development (MAD)\nSubmitted to: Sir Jamshed Iqbal',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Live App Summary Card
              buildWhiteCard(
                child: Column(
                  children: [
                    _summaryRow('Evaluation Mode', 'Option 1 (100% Frontend)'),
                    const Divider(),
                    _summaryRow('Total Saved Alarms', '$totalAlarms'),
                    const Divider(),
                    _summaryRow('Currently Active Alarms', '$activeAlarms'),
                    const Divider(),
                    _summaryRow('Default Snooze', '$snoozeMinutes mins'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: const TextStyle(color: Colors.grey))),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold, color: darkText),
          ),
        ],
      ),
    );
  }
}
