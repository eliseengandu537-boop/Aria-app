import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/reminder.dart';
import 'email_service.dart';
import 'whatsapp_launcher.dart';

const String kWhatsappActionId = 'send_whatsapp';
const String kEmailActionId = 'send_email';
const String kWhatsappPayloadPrefix = 'whatsapp:';
const String kEmailPayloadPrefix = 'email:';

/// Top-level callback so it survives across isolate boundaries when the user
/// taps a notification action while the app is in the background or killed.
@pragma('vm:entry-point')
void onNotificationResponse(NotificationResponse response) {
  final payload = response.payload;
  if (payload == null) return;

  if (payload.startsWith(kWhatsappPayloadPrefix) &&
      (response.actionId == null || response.actionId == kWhatsappActionId)) {
    // Payload format: "whatsapp:<phone>|<message>"
    final body = payload.substring(kWhatsappPayloadPrefix.length);
    final sep = body.indexOf('|');
    if (sep < 0) return;
    final phone = body.substring(0, sep);
    final message = body.substring(sep + 1);
    WhatsAppLauncher.open(phone: phone, message: message);
    return;
  }

  if (payload.startsWith(kEmailPayloadPrefix) &&
      response.actionId == kEmailActionId) {
    // Payload format: "email:<to>|<subject>|<body>"
    final body = payload.substring(kEmailPayloadPrefix.length);
    final parts = body.split('|');
    if (parts.length < 3) return;
    final to = parts[0];
    final subject = parts[1];
    final emailBody = parts.sublist(2).join('|');
    EmailService.instance.sendEmail(
      to: to,
      subject: subject,
      body: emailBody,
    );
    return;
  }
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    tzdata.initializeTimeZones();
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: onNotificationResponse,
      onDidReceiveBackgroundNotificationResponse: onNotificationResponse,
    );
    _initialized = true;
  }

  Future<bool> requestPermissions() async {
    final status = await Permission.notification.request();
    return status.isGranted;
  }

  Future<void> scheduleReminder({
    required String id,
    required String title,
    String? body,
    required DateTime when,
    ReminderRecurrence recurrence = ReminderRecurrence.none,
    String? whatsappPhone,
    String? whatsappMessage,
    String? emailTo,
    String? emailSubject,
    String? emailBody,
  }) async {
    await init();
    if (when.isBefore(DateTime.now()) &&
        recurrence == ReminderRecurrence.none) {
      return;
    }

    final notifId = id.hashCode & 0x7fffffff;
    final scheduled = tz.TZDateTime.from(when, tz.local);

    final hasWa = (whatsappPhone?.isNotEmpty ?? false) &&
        (whatsappMessage?.isNotEmpty ?? false);
    final hasEmail = (emailTo?.isNotEmpty ?? false) &&
        (emailSubject?.isNotEmpty ?? false) &&
        (emailBody?.isNotEmpty ?? false);

    final actions = <AndroidNotificationAction>[];
    if (hasWa) {
      actions.add(const AndroidNotificationAction(
        kWhatsappActionId,
        'Send via WhatsApp',
        showsUserInterface: true,
      ));
    }
    if (hasEmail) {
      actions.add(const AndroidNotificationAction(
        kEmailActionId,
        'Send Email',
        showsUserInterface: false,
      ));
    }

    final androidDetails = AndroidNotificationDetails(
      'reminders',
      'Reminders',
      channelDescription: 'Scheduled reminders',
      importance: Importance.high,
      priority: Priority.high,
      actions: actions.isEmpty ? null : actions,
    );
    final details = NotificationDetails(android: androidDetails);

    String? payload;
    if (hasEmail) {
      payload = '$kEmailPayloadPrefix$emailTo|$emailSubject|$emailBody';
    } else if (hasWa) {
      payload = '$kWhatsappPayloadPrefix$whatsappPhone|$whatsappMessage';
    }

    try {
      await _plugin.zonedSchedule(
        notifId,
        title,
        body,
        scheduled,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: _matchFor(recurrence),
        payload: payload,
      );
    } catch (e) {
      debugPrint('Failed to schedule notification: $e');
    }
  }

  DateTimeComponents? _matchFor(ReminderRecurrence r) {
    switch (r) {
      case ReminderRecurrence.none:
        return null;
      case ReminderRecurrence.daily:
        return DateTimeComponents.time;
      case ReminderRecurrence.weekly:
        return DateTimeComponents.dayOfWeekAndTime;
      case ReminderRecurrence.monthly:
        return DateTimeComponents.dayOfMonthAndTime;
      case ReminderRecurrence.yearly:
        return DateTimeComponents.dateAndTime;
    }
  }

  Future<void> cancelReminder(String id) async {
    final notifId = id.hashCode & 0x7fffffff;
    await _plugin.cancel(notifId);
  }
}
