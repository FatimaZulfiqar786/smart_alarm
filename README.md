# Smart Alarm App (Flutter / Dart)

**Course:** Mobile Application Development (MAD)  
**Instructor:** Sir Jamshed Iqbal  
**Submitted By:** Fatima Zulfiqar (`FA24-BCS-417`)  
**Evaluation Mode:** Option 1 — 100% Frontend Screens & Connected UI Workflows  

---

## Option 1 Feature Checklist (100% Complete & Connected)

| # | Feature / Screen | Description | Status |
|---|---|---|---|
| 1 | **Alarm Dashboard (`Screen1Home`)** | Live real-time clock & date (`DateTime.now()`), dynamic Active Alarm Hero Card, scrollable alarms list with ON/OFF toggles | Complete |
| 2 | **Navigation Drawer & Tabs** | Segmented tabs (`ALARM`, `TIMER`, `STOPWATCH`) and Coral Drawer (`Dashboard`, `Alarms`, `Timer`, `Stopwatch`, `Settings`, `Profile`) | Complete |
| 3 | **Create Alarm (`Screen2Set`)** | Defaults to current time + 1 min, `showTimePicker`, custom label, repeat days (`M T W T F S S`), snooze toggle, and tone selection | Complete |
| 4 | **Edit & Delete Alarm (`Screen3Edit`)** | Edit existing time, label, repeat days, snooze, and tone; delete with confirmation dialog | Complete |
| 5 | **Alarm Sound Picker (`Screen4Sound`)** | 5 real alarm tones (`Electric Bell`, `Jungle Morning`, `Ceramic`, `Rooster Crow`, `Ocean Breeze`) with live audio preview | Complete |
| 6 | **Alarm Ringing (`Screen5Ringing`)** | Animated ringing bell, looping Android `USAGE_ALARM` audio + vibration, real-time `SNOOZE` and `DISMISS ALARM` | Complete |
| 7 | **Countdown Timer (`_buildTimerTab`)** | Quick presets (`1`, `5`, `10`, `15 min`), `-1 / +1 min`, `START`/`PAUSE`, `RESET`, and completion alert with alarm bell | Complete |
| 8 | **Stopwatch (`_buildStopwatchTab`)** | High-precision `Stopwatch` (`MM : SS . CC`), `START`/`PAUSE`, `LAP` history list, and `RESET` | Complete |
| 9 | **Settings (`Screen6Settings`)** | Default snooze duration (`5`/`10`/`15 min`), `24-Hour Time Format` toggle, `Vibrate on Alarm`, and `Alarm Volume` slider | Complete |
| 10 | **Profile (`Screen7Profile`)** | Student & course details with live summary of total alarms, active alarms, and default snooze | Complete |

---

## Project Structure

- [lib/main.dart](lib/main.dart) — Complete single-file beginner-friendly Flutter UI & state management with viva comments
- [android/app/src/main/kotlin/com/example/smartalarm/smart_alarm/MainActivity.kt](android/app/src/main/kotlin/com/example/smartalarm/smart_alarm/MainActivity.kt) — Native Android `MediaPlayer` (`USAGE_ALARM`) & `Vibrator` channel (`smart_alarm/audio`)
- [android/app/src/main/res/raw/](android/app/src/main/res/raw/) — 5 bundled `.wav` alarm ringtone files
- [test/all_screens_test.dart](test/all_screens_test.dart) & [test/widget_test.dart](test/widget_test.dart) — End-to-end widget tests covering all Option 1 screens and workflows

---

## How to Run in Android Studio

1. Open `C:\Users\fatim\AndroidStudioProjects\smart_alarm` in Android Studio.
2. Select an Android Emulator or connected physical Android device.
3. Click **Run ▶** (or run `flutter run` in terminal).
4. To verify checks and tests:
   ```bash
   flutter analyze
   flutter test
   ```
