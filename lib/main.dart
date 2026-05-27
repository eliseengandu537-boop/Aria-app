import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'services/ads_service.dart';
import 'services/auth_service.dart';
import 'services/calendar_service.dart';
import 'services/email_service.dart';
import 'services/notification_service.dart';
import 'services/purchase_service.dart';
import 'services/subscription_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await AndroidAlarmManager.initialize();

  await NotificationService.instance.init();
  await NotificationService.instance.requestPermissions();
  await AdsService.instance.init();

  final subs = SubscriptionService();
  final purchases = PurchaseService(subs);
  await purchases.init();

  final calendar = CalendarService();
  await calendar.init();

  await EmailService.instance.tryRestoreSignIn();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider.value(value: subs),
        ChangeNotifierProvider.value(value: purchases),
        ChangeNotifierProvider.value(value: calendar),
        ChangeNotifierProvider.value(value: EmailService.instance),
      ],
      child: const AriaApp(),
    ),
  );
}
