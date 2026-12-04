import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/auth/auth_gate.dart';
import 'core/auth/auth_session.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'manage_alarm/alarm_provider.dart';
import 'manage_medicine/medicine_provider.dart';
import 'profile/profile_provider.dart';
import 'settings/settings_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Load the saved theme first, so the app does not flash the wrong colors.
  final settings = SettingsProvider();
  await settings.load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthSession()),
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
        ChangeNotifierProvider(create: (_) => MedicineProvider()),
        ChangeNotifierProvider(create: (_) => AlarmProvider()),
        ChangeNotifierProvider.value(value: settings),
        // Login and Sign up create their own providers inside their folders.
        // Next module: medication history.
      ],
      child: const MedTakeApp(),
    ),
  );
}

class MedTakeApp extends StatelessWidget {
  const MedTakeApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return MaterialApp(
      title: 'MedTake Reminder',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(settings.accent, Brightness.light),
      darkTheme: AppTheme.build(settings.accent, Brightness.dark),
      themeMode: settings.themeMode,
      home: const AuthGate(),
    );
  }
}