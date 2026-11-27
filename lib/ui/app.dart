import 'package:flutter/material.dart';

import '../state/app_controller.dart';
import 'screens/create_screen.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/settings_screen.dart';
import 'theme/app_theme.dart';

class RandomDreamApp extends StatefulWidget {
  const RandomDreamApp({Key? key}) : super(key: key);

  @override
  State<RandomDreamApp> createState() => _RandomDreamAppState();
}

class _RandomDreamAppState extends State<RandomDreamApp> {
  final AppController _controller = AppController();
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _controller.initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _select(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'RandomDream',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: ThemeMode.system,
          home: Scaffold(
            body: IndexedStack(
              index: _index,
              children: <Widget>[
                HomeScreen(controller: _controller, onIndexChanged: _select),
                CreateScreen(controller: _controller, onIndexChanged: _select),
                HistoryScreen(controller: _controller, onIndexChanged: _select),
                SettingsScreen(controller: _controller, onIndexChanged: _select),
              ],
            ),
          ),
        );
      },
    );
  }
}
