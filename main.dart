// ==============================================================================
// Course: Mobile Application Development (MAD)
// Submitted to: Sir Jamshed Iqbal
// Submitted by: sumaira zaman
// Registration No: FA24-BCS-244
// Project: Smart Alarm App (Complete Option 1 - Beginner Friendly Code for Viva)
// ==============================================================================

import 'dart:convert';
import 'dart:async'; // Used for Countdown Timer and Stopwatch updates
import 'dart:io'; // Weather API requests
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Used for simple tap feedback on sound picker

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SmartAlarmApp());
}

// ==============================================================================
// APP THEME COLORS (Kept as simple constants so all screens look consistent)
// ==============================================================================
const Color coral = Color(0xFFFF5268); // Default coral theme color
const List<Color> appThemeColors = [Color(0xFFFF5268), Color(0xFF2878D0), Color(0xFF7954B8), Color(0xFF26966F), Color(0xFF263238)];
final ValueNotifier<int> selectedThemeIndex = ValueNotifier<int>(0); // Fixed Coral theme
const Color bgLight = Color(0xFFF6F8FB); // Soft light background
const Color darkText = Color(0xFF1E293B); // Dark slate text color
Color get appPageBackground => selectedThemeIndex.value == 4 ? const Color(0xFF121820) : bgLight;
Color get appCardBackground => selectedThemeIndex.value == 4 ? const Color(0xFF202A35) : Colors.white;

// ==============================================================================
// ROOT WIDGET OF THE APPLICATION
// ==============================================================================
class SmartAlarmApp extends StatelessWidget {
  const SmartAlarmApp({super.key});

  ThemeData _themeFor(int index) {
    final safeIndex = index.clamp(0, appThemeColors.length - 1);
    final seed = appThemeColors[safeIndex];
    final isDark = safeIndex == 4;
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: isDark ? Brightness.dark : Brightness.light,
      primary: seed,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: isDark ? const Color(0xFF121820) : const Color(0xFFF6F8FB),
      cardColor: isDark ? const Color(0xFF202A35) : Colors.white,
      dialogTheme: DialogThemeData(backgroundColor: isDark ? const Color(0xFF202A35) : Colors.white),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: isDark ? const Color(0xFF202A35) : Colors.white),
      drawerTheme: DrawerThemeData(backgroundColor: isDark ? const Color(0xFF202A35) : Colors.white),
      cardTheme: CardThemeData(color: isDark ? const Color(0xFF202A35) : Colors.white, surfaceTintColor: Colors.transparent),
      inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: isDark ? const Color(0xFF263341) : const Color(0xFFF6F8FB)),
      checkboxTheme: CheckboxThemeData(fillColor: WidgetStatePropertyAll(seed)),
      switchTheme: SwitchThemeData(thumbColor: WidgetStatePropertyAll(seed)),
      appBarTheme: AppBarTheme(backgroundColor: seed, foregroundColor: Colors.white),
      floatingActionButtonTheme: FloatingActionButtonThemeData(backgroundColor: seed, foregroundColor: Colors.white),
      snackBarTheme: SnackBarThemeData(backgroundColor: isDark ? const Color(0xFF334155) : const Color(0xFF263238)),
    );
  }

  @override
  Widget build(BuildContext context) {
    // IMPORTANT: Keep MaterialApp/Navigator mounted while changing the theme.
    // Rebuilding MaterialApp while a dialog/route is open can detach Elements
    // and cause Flutter ancestor/dependents assertion failures.
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart Alarm',
      theme: _themeFor(0),
      builder: (context, child) {
        return ValueListenableBuilder<int>(
          valueListenable: selectedThemeIndex,
          builder: (context, index, _) => Theme(
            data: _themeFor(index),
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
      home: const Screen1Home(),
    );
  }
}

// ==============================================================================
// DATA MODELS (Simple classes to store Alarm data & App Settings cleanly)
// ==============================================================================

// Model class representing one Alarm in the list
// Local Android storage backend (no internet required).
class AlarmExtras {
  static const channel = MethodChannel('smart_alarm/extras');
  static Future<bool> permission() async {
    try { return await channel.invokeMethod<bool>('permission') ?? false; }
    catch (_) { return false; }
  }
  static Future<void> notify(String label) async {
    try { await channel.invokeMethod('notify', {'label': label}); } catch (_) {}
  }
  static Future<void> cancel() async {
    try { await channel.invokeMethod('cancel'); } catch (_) {}
  }
  static Future<String?> photo() => channel.invokeMethod<String>('photo');
  static Future<String?> camera() => channel.invokeMethod<String>('camera');
  static Future<String?> gallery() => channel.invokeMethod<String>('gallery');
  static Future<void> clearPhoto() => channel.invokeMethod<void>('clearPhoto');
}

class AlarmScheduler {
  static const MethodChannel _channel = MethodChannel('smart_alarm/alarm_scheduler');
  static Future<void> sync() async {
    try { await _channel.invokeMethod('sync'); } catch (_) {}
  }
  static Future<void> cancel(String id) async {
    try { await _channel.invokeMethod('cancel', {'id': id}); } catch (_) {}
  }
}

class AlarmStore {
  static const _channel = MethodChannel('smart_alarm/storage');
  static Future<String?> load() => _channel.invokeMethod<String>('load');
  static Future<void> save(String data) => _channel.invokeMethod<void>('save', data);
}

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
    padding: padding,
    decoration: BoxDecoration(
      color: appCardBackground,
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A000000),
          blurRadius: 10,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: child,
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
      backgroundColor: Theme.of(context).colorScheme.primary,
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

  bool storageReady = false;
  bool storageError = false;
  Future<void> _loadData() async {
    try {
      final raw = await AlarmStore.load();
      if (!mounted) return;
      if (raw != null) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        final saved = (data['alarms'] as List).map((e) => AlarmItem(
          id: e['id'] as String, hour24: e['hour24'] as int,
          minute: e['minute'] as int, label: e['label'] as String,
          days: Set<int>.from(e['days'] as List),
          isEnabled: e['isEnabled'] as bool,
          snoozeEnabled: e['snoozeEnabled'] as bool, sound: e['sound'] as String,
        )).toList();
        final v = data['settings'] as Map<String, dynamic>;
        setState(() {
          alarms = saved;
          settings = AppSettings(snoozeMinutes: v['snoozeMinutes'] as int,
            use24HourFormat: v['use24HourFormat'] as bool,
            vibrateEnabled: v['vibrateEnabled'] as bool,
            alarmVolume: (v['alarmVolume'] as num).toDouble(),
            );
        });
      }
      await AlarmScheduler.sync();
      if (mounted) setState(() => storageReady = true);
    } catch (_) {
      if (mounted) setState(() { storageReady = true; storageError = true; });
    }
  }
  Future<void> _saveData() async {
    if (!storageReady || storageError) return;
    final data = jsonEncode({
      'alarms': alarms.map((a) => {'id': a.id, 'hour24': a.hour24,
        'minute': a.minute, 'label': a.label, 'days': a.days.toList(),
        'isEnabled': a.isEnabled, 'snoozeEnabled': a.snoozeEnabled, 'sound': a.sound}).toList(),
      'settings': {'snoozeMinutes': settings.snoozeMinutes,
        'use24HourFormat': settings.use24HourFormat, 'vibrateEnabled': settings.vibrateEnabled,
        'alarmVolume': settings.alarmVolume}
    });
    try { await AlarmStore.save(data); await AlarmScheduler.sync(); } catch (_) {
      if (mounted) { setState(() => storageError = true);
        showAppMessage(context, 'Could not save alarm data.'); }
    }
  }

  @override
  void initState() {
    super.initState();
    _loadData();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AlarmExtras.permission();
    });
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

    if (isRingingNow || !storageReady) return;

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
      _saveData();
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
    await AlarmExtras.notify('Alarm: ${alarm.label} - ${alarm.formatTime()}');
    if (!mounted) { isRingingNow = false; return; }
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
    await AlarmExtras.cancel();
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
    if (!storageReady) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      backgroundColor: appPageBackground,

      // 1. TOP APP BAR
      appBar: AppBar(
        backgroundColor: appThemeColors[selectedThemeIndex.value.clamp(0, appThemeColors.length - 1)],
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
        backgroundColor: Theme.of(context).colorScheme.primary,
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
                      icon: Icons.checklist,
                      title: 'Daily Routine',
                      isSelected: false,
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RoutinePage())),
                    ),
                    _drawerItem(
                      icon: Icons.cloud_outlined,
                      title: 'Weather – Sahiwal',
                      isSelected: false,
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WeatherPage())),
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
                  'Sumaira Zaman • FA24-BCS-244',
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
        backgroundColor: Theme.of(context).colorScheme.primary,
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
                      _saveData();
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
              separatorBuilder: (context, index) => const Divider(height: 1),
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
                    activeThumbColor: coral,
                    onChanged: (val) {
                      setState(() => alarm.isEnabled = val);
                      _saveData();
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
                      _saveData();
                      showAppMessage(context, 'Alarm deleted');
                    } else if (result is AlarmItem) {
                      setState(() => alarms[index] = result);
                      _saveData();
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
                    backgroundColor: Theme.of(context).colorScheme.primary,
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
                  backgroundColor: Theme.of(context).colorScheme.primary,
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
              separatorBuilder: (context, index) => const Divider(height: 1),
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
      backgroundColor: appPageBackground,
      appBar: AppBar(
        backgroundColor: appThemeColors[selectedThemeIndex.value.clamp(0, appThemeColors.length - 1)],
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
                          activeThumbColor: coral,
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
              backgroundColor: Theme.of(context).colorScheme.primary,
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
      backgroundColor: appPageBackground,
      appBar: AppBar(
        backgroundColor: appThemeColors[selectedThemeIndex.value.clamp(0, appThemeColors.length - 1)],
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
                          activeThumbColor: coral,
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
                    backgroundColor: Theme.of(context).colorScheme.primary,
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

  final List<Map<String, String>> customSounds = [];

  Future<void> pickAudio() async {
    try {
      final item = await AlarmAudio._channel.invokeMapMethod<String, dynamic>('pickAudio');
      if (!mounted || item == null) return;
      final id = item['id'] as String;
      setState(() {
        customSounds.add({'name': id, 'desc': item['name'] as String});
        chosen = id;
      });
      await AlarmAudio.play(id);
    } catch (_) {
      if (mounted) showAppMessage(context, 'Audio select nahi hui');
    }
  }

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
      backgroundColor: appPageBackground,
      appBar: AppBar(
        backgroundColor: appThemeColors[selectedThemeIndex.value.clamp(0, appThemeColors.length - 1)],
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
              itemCount: sounds.length + customSounds.length + 1,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, i) {
                if (i == 0) {
                  return ListTile(
                    leading: const Icon(Icons.folder_open, color: coral),
                    title: const Text('Choose Naat / Song / Audio'),
                    subtitle: const Text('Select an audio file from your phone'),
                    onTap: pickAudio,
                  );
                }
                final item = i <= sounds.length ? sounds[i - 1] : customSounds[i - 1 - sounds.length];
                final name = item['name']!;
                final desc = item['desc']!;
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
                    name.startsWith('custom:') ? desc : name,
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
      backgroundColor: Theme.of(context).colorScheme.primary,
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
      backgroundColor: appPageBackground,
      appBar: AppBar(
        backgroundColor: appThemeColors[selectedThemeIndex.value.clamp(0, appThemeColors.length - 1)],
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
                      activeThumbColor: coral,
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
                      activeThumbColor: coral,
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
                      activeColor: Theme.of(context).colorScheme.primary,
                      onChanged: (v) {
                        setState(() => editable.alarmVolume = v);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Save Settings Button
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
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
class Screen7Profile extends StatefulWidget {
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
  State<Screen7Profile> createState() => _Screen7ProfileState();
}

class _Screen7ProfileState extends State<Screen7Profile> {
  String? photo;
  @override
  void initState() {
    super.initState();
    _loadPhoto();
  }
  Future<void> _loadPhoto() async {
    try {
      final value = await AlarmExtras.photo();
      if (mounted) setState(() => photo = value);
    } catch (_) {}
  }
  Future<void> _removePhoto() async {
    try { await AlarmExtras.clearPhoto(); if (mounted) setState(() => photo = null); }
    catch (_) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Photo remove nahi hui'))); }
  }
  Future<void> _takePhoto({bool gallery = false}) async {
    try {
      final value = await (gallery ? AlarmExtras.gallery() : AlarmExtras.camera());
      if (mounted && value != null) setState(() => photo = value);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Photo open nahi hui')));
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appPageBackground,
      appBar: AppBar(
        backgroundColor: appThemeColors[selectedThemeIndex.value.clamp(0, appThemeColors.length - 1)],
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
                child: Column(
                  children: [
                    InkWell(
                      onTap: _takePhoto,
                      child: CircleAvatar(
                        radius: 40,
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        backgroundImage: photo == null ? null : MemoryImage(base64Decode(photo!)),
                        child: photo == null ? const Icon(Icons.person, size: 42, color: Colors.white) : null,
                      ),
                    ),
                    TextButton.icon(onPressed: _takePhoto,
                      icon: const Icon(Icons.camera_alt),
                      label: const Text('Take Photo')),
                    TextButton.icon(onPressed: () => _takePhoto(gallery: true),
                      icon: const Icon(Icons.photo_library),
                      label: const Text('Choose from Gallery')),
                    if (photo != null)
                      TextButton.icon(onPressed: _removePhoto,
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        label: const Text('Remove Profile Photo', style: TextStyle(color: Colors.red))),
                    const SizedBox(height: 14),
                    Text(
                      'Sumaira Zaman',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: darkText,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'FA24-BCS-244',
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
                    _summaryRow('Evaluation Mode', 'Option 1 (100% Frontend + Backend)'),
                    const Divider(),
                    _summaryRow('Total Saved Alarms', '${widget.totalAlarms}'),
                    const Divider(),
                    _summaryRow('Currently Active Alarms', '${widget.activeAlarms}'),
                    const Divider(),
                    _summaryRow('Default Snooze', '${widget.snoozeMinutes} mins'),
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
class RoutinePage extends StatefulWidget {
  const RoutinePage({super.key});
  @override
  State<RoutinePage> createState() => _RoutinePageState();
}

class _RoutinePageState extends State<RoutinePage> {
  static const channel = MethodChannel('smart_alarm/routine');
  static const permissionChannel = MethodChannel('smart_alarm/routine_permissions');
  List<Map<String, dynamic>> tasks = [];
  bool notificationAllowed = true;
  bool exactAlarmAllowed = true;
  bool checkingPermissions = true;

  @override
  void initState() {
    super.initState();
    load();
    checkPermissions();
  }

  Future<void> checkPermissions() async {
    try {
      final status = await permissionChannel.invokeMapMethod<String, dynamic>('status');
      if (!mounted || status == null) return;
      setState(() {
        notificationAllowed = status['notifications'] == true;
        exactAlarmAllowed = status['exactAlarms'] == true;
        checkingPermissions = false;
      });
    } catch (_) {
      if (mounted) setState(() => checkingPermissions = false);
    }
  }

  Future<void> requestNotificationPermission() async {
    try { await permissionChannel.invokeMethod('requestNotifications'); } catch (_) {}
    await checkPermissions();
  }

  Future<void> openExactAlarmSettings() async {
    try { await permissionChannel.invokeMethod('openExactAlarmSettings'); } catch (_) {}
    await Future<void>.delayed(const Duration(milliseconds: 500));
    await checkPermissions();
  }

  Future<void> load() async {
    try {
      final raw = await channel.invokeMethod<String>('load') ?? '[]';
      final decoded = (jsonDecode(raw) as List)
          .map((e) => Map<String, dynamic>.from(e as Map)).toList();
      if (mounted) setState(() => tasks = decoded);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load routines: $e')));
    }
  }

  Future<void> save() async {
    try {
      await channel.invokeMethod('save', jsonEncode(tasks));
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Routine could not be scheduled: $e')));
    }
  }

  Future<void> edit([int? index]) async {
    final old = index == null ? null : tasks[index];
    final controller = TextEditingController(text: old?['title'] ?? '');
    var time = TimeOfDay(hour: old?['hour'] ?? 8, minute: old?['minute'] ?? 0);
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, update) => AlertDialog(
        title: Text(index == null ? 'Add daily task' : 'Edit task'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: controller, textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Task name')),
          TextButton(onPressed: () async {
            final picked = await showTimePicker(context: ctx, initialTime: time);
            if (picked != null && ctx.mounted) {
              update(() => time = picked);
            }
          }, child: Text('Time: ${time.format(ctx)}')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () {
            if (controller.text.trim().isEmpty) return;
            Navigator.pop(ctx, <String, dynamic>{
              'id': old?['id'] ?? (DateTime.now().millisecondsSinceEpoch % 1000000000 + 1000),
              'title': controller.text.trim(), 'hour': time.hour,
              'minute': time.minute, 'done': old?['done'] == true,
            });
          }, child: const Text('Save')),
        ],
      )),
    );
    controller.dispose();
    if (result == null || !mounted) return;
    setState(() {
      if (index == null) { tasks.add(result); } else { tasks[index] = result; }
    });
    await save();
    await checkPermissions();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Daily Routine')),
      floatingActionButton: FloatingActionButton(onPressed: () => edit(),
        child: const Icon(Icons.add)),
      body: Column(children: [
        if (!checkingPermissions && (!notificationAllowed || !exactAlarmAllowed))
          Material(
            color: cs.errorContainer,
            child: Padding(padding: const EdgeInsets.all(12), child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Allow permissions for reliable reminders',
                  style: TextStyle(color: cs.onErrorContainer, fontWeight: FontWeight.bold)),
                if (!notificationAllowed) TextButton.icon(
                  onPressed: requestNotificationPermission,
                  icon: const Icon(Icons.notifications_active),
                  label: const Text('Allow notifications')),
                if (!exactAlarmAllowed) TextButton.icon(
                  onPressed: openExactAlarmSettings,
                  icon: const Icon(Icons.alarm),
                  label: const Text('Allow exact alarms')),
              ],
            )),
          ),
        Expanded(child: tasks.isEmpty
          ? const Center(child: Text('No daily routines yet. Tap + to add one.'))
          : ListView.builder(itemCount: tasks.length, itemBuilder: (context, i) {
              final task = tasks[i];
              return Card(margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                child: ListTile(
                  leading: Checkbox(value: task['done'] == true, onChanged: (v) async {
                    setState(() => task['done'] = v ?? false);
                    await save();
                  }),
                  title: Text(task['title']?.toString() ?? ''),
                  subtitle: Text(TimeOfDay(hour: task['hour'] ?? 8,
                    minute: task['minute'] ?? 0).format(context)),
                  onTap: () => edit(i),
                  trailing: IconButton(icon: const Icon(Icons.delete_outline),
                    onPressed: () async { setState(() => tasks.removeAt(i)); await save(); }),
                ));
            })),
      ]),
    );
  }
}


// WEATHER PAGE: Sahiwal live weather from the free Open-Meteo API.
// Background weather-change alerts are checked approximately once per hour by Android.
class WeatherPage extends StatefulWidget {
  const WeatherPage({super.key});
  @override
  State<WeatherPage> createState() => _WeatherPageState();
}

class _WeatherPageState extends State<WeatherPage> {
  Map<String, dynamic>? weather;
  bool loading = true;
  String? error;

  @override
  void initState() { super.initState(); loadWeather(); }

  String description(int code) {
    if (code == 0) return 'Clear / Sunny';
    if ([1, 2].contains(code)) return 'Mostly clear / Partly cloudy';
    if (code == 3) return 'Cloudy';
    if ([45, 48].contains(code)) return 'Fog';
    if ([51, 53, 55, 56, 57].contains(code)) return 'Drizzle';
    if ([61, 63, 65, 66, 67, 80, 81, 82].contains(code)) return 'Rain';
    if ([71, 73, 75, 77, 85, 86].contains(code)) return 'Snow';
    if ([95, 96, 99].contains(code)) return 'Thunderstorm';
    return 'Changing weather';
  }

  IconData weatherIcon(int code) {
    if (code == 0) return Icons.wb_sunny;
    if ([1, 2, 3].contains(code)) return Icons.cloud;
    if ([45, 48].contains(code)) return Icons.cloud_queue;
    if ([51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82].contains(code)) return Icons.water_drop;
    if ([95, 96, 99].contains(code)) return Icons.thunderstorm;
    if ([71, 73, 75, 77, 85, 86].contains(code)) return Icons.ac_unit;
    return Icons.cloud_queue;
  }

  Future<void> loadWeather() async {
    setState(() { loading = true; error = null; });
    HttpClient? client;
    try {
      client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
      final uri = Uri.parse('https://api.open-meteo.com/v1/forecast?latitude=30.6682&longitude=73.1114&current=temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,weather_code,wind_speed_10m&daily=weather_code,temperature_2m_max,temperature_2m_min&timezone=Asia%2FKarachi&forecast_days=3');
      final request = await client.getUrl(uri);
      final response = await request.close();
      if (response.statusCode != 200) throw Exception('Weather service response: ${response.statusCode}');
      final body = await response.transform(utf8.decoder).join();
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      if (mounted) setState(() { weather = decoded; loading = false; });
    } catch (_) {
      if (mounted) setState(() { error = 'Weather load nahi ho saka. Internet check karke Refresh karein.'; loading = false; });
    } finally { client?.close(force: true); }
  }

  @override
  Widget build(BuildContext context) {
    final current = weather?['current'] as Map<String, dynamic>?;
    final daily = weather?['daily'] as Map<String, dynamic>?;
    final code = (current?['weather_code'] as num?)?.toInt() ?? -1;
    return Scaffold(
      appBar: AppBar(title: const Text('Weather – Sahiwal'), actions: [IconButton(onPressed: loadWeather, icon: const Icon(Icons.refresh), tooltip: 'Refresh')]),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(error!, textAlign: TextAlign.center), const SizedBox(height: 12), ElevatedButton(onPressed: loadWeather, child: const Text('Try again'))])))
              : RefreshIndicator(
                  onRefresh: loadWeather,
                  child: ListView(padding: const EdgeInsets.all(20), children: [
                    Card(child: Padding(padding: const EdgeInsets.all(22), child: Column(children: [
                      const Text('SAHIWAL, PAKISTAN', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                      const SizedBox(height: 16), Icon(weatherIcon(code), size: 76, color: coral),
                      const SizedBox(height: 8), Text('${(current?['temperature_2m'] as num?)?.round() ?? '--'}°C', style: const TextStyle(fontSize: 42, fontWeight: FontWeight.bold)),
                      Text(description(code), style: const TextStyle(fontSize: 18)), const SizedBox(height: 16),
                      Text('Feels like ${(current?['apparent_temperature'] as num?)?.round() ?? '--'}°C  •  Humidity ${(current?['relative_humidity_2m'] as num?)?.round() ?? '--'}%'),
                      Text('Wind ${(current?['wind_speed_10m'] as num?)?.round() ?? '--'} km/h  •  Rain ${(current?['precipitation'] as num?)?.toStringAsFixed(1) ?? '--'} mm'),
                    ]))),
                    const SizedBox(height: 12), const Text('3-Day Forecast', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    if (daily != null) for (int i = 0; i < (daily['time'] as List).length; i++) Card(child: ListTile(
                      leading: Icon(weatherIcon((daily['weather_code'] as List)[i] as int), color: coral),
                      title: Text((daily['time'] as List)[i].toString()),
                      subtitle: Text(description((daily['weather_code'] as List)[i] as int)),
                      trailing: Text('${((daily['temperature_2m_max'] as List)[i] as num).round()}° / ${((daily['temperature_2m_min'] as List)[i] as num).round()}°'),
                    )),
                    const SizedBox(height: 12),
                    const Card(child: Padding(padding: EdgeInsets.all(14), child: Text('Weather alerts ON: Android Sahiwal weather ko taqreeban har 1 ghantay baad check karega. Sunny, rain, fog, cloudy ya thunderstorm category badalne par notification bheji ja sakti hai. Exact real-time alert ki guarantee nahi; internet aur notification permission zaroori hain.'))),
                  ]),
                ),
    );
  }
}
