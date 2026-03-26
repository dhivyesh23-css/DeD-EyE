import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:screen_state/screen_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SleepTrackerService {
  // Make it a singleton so the Dashboard can easily access the same data
  static final SleepTrackerService _instance = SleepTrackerService._internal();
  factory SleepTrackerService() => _instance;
  SleepTrackerService._internal();

  static const _platform = MethodChannel('com.myapp.sleep/alarm');
  final Screen _screen = Screen();

  DateTime? sleepStart;
  DateTime? wakeUpTime;

  // This is the live stream your UI will listen to
  final ValueNotifier<List<Map<String, dynamic>>> telemetryLogs = ValueNotifier(
    [],
  );

  // 1. Initialize Screen Tracking & Load Past Logs
  Future<void> initScreenTracking() async {
    await loadLocalLogs();

    _screen.screenStateStream.listen((ScreenStateEvent event) {
      if (event.name == "screen_off") {
        sleepStart = DateTime.now();
        logEvent("SCREEN_OFF", "System entering deep sleep standby.");
      } else if (event.name == "screen_on") {
        wakeUpTime = DateTime.now();
        logEvent("SCREEN_ON", "System active. Biometrics engaged.");
        _calculateSleepCycle();
      }
    });
  }

  // 2. Get Next System Alarm
  Future<DateTime?> getNextAlarm() async {
    try {
      final int? timestamp = await _platform.invokeMethod('getNextAlarm');
      if (timestamp != null) {
        DateTime alarmTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
        logEvent(
          "ALARM_SYNC",
          "Next wake sequence detected at ${alarmTime.hour}:${alarmTime.minute.toString().padLeft(2, '0')}",
        );
        return alarmTime;
      }
    } on PlatformException catch (e) {
      print("Failed to get alarm: ${e.message}");
    }
    return null;
  }

  void _calculateSleepCycle() {
    if (sleepStart != null && wakeUpTime != null) {
      final duration = wakeUpTime!.difference(sleepStart!);
      logEvent(
        "SLEEP_CYCLE",
        "Duration logged: ${duration.inHours}h ${duration.inMinutes % 60}m",
      );
    }
  }

  // --- LOCAL STORAGE LOGIC ---
  Future<void> logEvent(String event, String details) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();

    final newLog = {
      'event': event,
      'details': details,
      'timestamp': now.toIso8601String(),
    };

    // Grab existing, add new to top, keep only last 15
    final List<String> logs = prefs.getStringList('local_telemetry') ?? [];
    logs.insert(0, jsonEncode(newLog));
    if (logs.length > 15) logs.removeLast();

    await prefs.setStringList('local_telemetry', logs);
    _updateUiStream(logs);
  }

  Future<void> loadLocalLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final logs = prefs.getStringList('local_telemetry') ?? [];
    _updateUiStream(logs);
  }

  void _updateUiStream(List<String> rawLogs) {
    telemetryLogs.value = rawLogs
        .map((e) => jsonDecode(e) as Map<String, dynamic>)
        .toList();
  }
}
