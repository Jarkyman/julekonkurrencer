import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'firebase_options.dart';
import 'services/app_picker.dart';
import 'screens/home_screen.dart';
import 'services/analytics_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final analytics = AnalyticsService();
  // Warm up app list on Android so app chooser opens faster.
  AppPickerService().warmUp();
  await _initFirebase(analytics);
  runApp(JulekonkurrencerApp(analytics: analytics));
}

Future<void> _initFirebase(AnalyticsService analytics) async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await analytics.init();
  } catch (error) {
    debugPrint('Firebase init skipped: $error');
  }
}

class JulekonkurrencerApp extends StatelessWidget {
  const JulekonkurrencerApp({super.key, required this.analytics});

  final AnalyticsService analytics;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'JuleKonkurrencer',
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('da')],
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: HomeScreen(analytics: analytics),
    );
  }
}
