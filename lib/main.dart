import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/home_screen.dart';
import 'services/ad_service.dart';
import 'services/analytics_service.dart';
import 'services/notification_service.dart';
import 'ui/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await AnalyticsService.instance.init();
  runApp(const PathOutApp());
  WidgetsBinding.instance.addPostFrameCallback((_) {
    AdService.instance.init();
    NotificationService.instance.init();
  });
}

class PathOutApp extends StatefulWidget {
  const PathOutApp({super.key});

  @override
  State<PathOutApp> createState() => _PathOutAppState();
}

class _PathOutAppState extends State<PathOutApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NotificationService.instance.init();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      NotificationService.instance.onForeground();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      NotificationService.instance.onBackground();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Path Out',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const HomeScreen(),
    );
  }
}
