import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/home_screen.dart';
import 'screens/update_required_screen.dart';
import 'services/ad_service.dart';
import 'services/analytics_service.dart';
import 'services/notification_service.dart';
import 'services/update_service.dart';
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
  bool _checkingUpdate = true;
  bool _updateRequired = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NotificationService.instance.init();
    _checkUpdate();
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
      AdService.instance.preload();
      _checkUpdate();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      NotificationService.instance.onBackground();
    }
  }

  Future<void> _checkUpdate() async {
    final required = await UpdateService.instance.isUpdateRequired();
    if (!mounted) return;
    setState(() {
      _updateRequired = required;
      _checkingUpdate = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Path Out',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: _updateRequired ? const UpdateRequiredScreen() : const HomeScreen(),
      builder: (context, child) {
        if (_checkingUpdate) {
          return const Scaffold(
            backgroundColor: Color(0xFF16324F),
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image(
                    image: AssetImage('assets/icon.png'),
                    width: 168,
                    height: 168,
                    filterQuality: FilterQuality.high,
                  ),
                  SizedBox(height: 28),
                  CircularProgressIndicator(color: AppColors.parchment),
                ],
              ),
            ),
          );
        }
        return child ?? const SizedBox.shrink();
      },
    );
  }
}
