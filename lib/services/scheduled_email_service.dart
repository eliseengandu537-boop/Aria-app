import 'dart:convert';

import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../firebase_options.dart';
import 'email_service.dart';

const String _prefsKeyPrefix = 'remindly_email_';

/// Schedules and fires email sends at exact times via Android's AlarmManager.
///
/// Reliability ~95% on stock Android. Aggressive OEMs (Xiaomi, Samsung,
/// Huawei) may delay or skip alarms in extreme battery-save modes. As a
/// safety net we ALSO keep the "Send Email" notification action so the user
/// can manually trigger if the alarm got killed.
class ScheduledEmailService {
  ScheduledEmailService._();

  /// Saves the email payload locally and schedules an exact-time alarm.
  static Future<void> schedule({
    required String reminderId,
    required DateTime when,
    required String to,
    required String subject,
    required String body,
  }) async {
    final alarmId = reminderId.hashCode & 0x7fffffff;

    final payload = jsonEncode({'to': to, 'subject': subject, 'body': body});
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_prefsKeyPrefix$alarmId', payload);

    await AndroidAlarmManager.oneShotAt(
      when,
      alarmId,
      emailAlarmCallback,
      exact: true,
      wakeup: true,
      rescheduleOnReboot: true,
      allowWhileIdle: true,
    );
  }

  /// Cancels any pending email alarm for [reminderId].
  static Future<void> cancel(String reminderId) async {
    final alarmId = reminderId.hashCode & 0x7fffffff;
    await AndroidAlarmManager.cancel(alarmId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_prefsKeyPrefix$alarmId');
  }
}

/// Background-isolate entry point fired by AlarmManager at the scheduled
/// time. Must be a top-level function with the entry-point pragma so it
/// survives tree-shaking.
@pragma('vm:entry-point')
Future<void> emailAlarmCallback(int alarmId) async {
  try {
    WidgetsFlutterBinding.ensureInitialized();
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_prefsKeyPrefix$alarmId');
    if (raw == null) return;
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final to = data['to'] as String? ?? '';
    final subject = data['subject'] as String? ?? '';
    final body = data['body'] as String? ?? '';
    if (to.isEmpty || subject.isEmpty || body.isEmpty) return;

    await EmailService.instance.tryRestoreSignIn();
    final ok = await EmailService.instance.sendEmail(
      to: to,
      subject: subject,
      body: body,
    );
    if (ok) {
      await prefs.remove('$_prefsKeyPrefix$alarmId');
    }
  } catch (e) {
    debugPrint('Email alarm callback failed: $e');
  }
}
