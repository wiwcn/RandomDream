import 'package:flutter/material.dart';

import '../state/app_controller.dart';
import 'screens/create_screen.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/models_screen.dart';
import 'screens/settings_screen.dart';
import 'theme/app_theme.dart';

class RandomDreamApp extends StatefulWidget {
  const RandomDreamApp({Key? key, this.initialIndex = 0}) : super(key: key);

  /// Starting tab. Defaults to 0; useful for deep links and screenshot tests.
  final int initialIndex;

  @override
  State<RandomDreamApp> createState() => _RandomDreamAppState();
}

class _RandomDreamAppState extends State<RandomDreamApp> {
  final AppController _controller = AppController();
  late int _index = widget.initialIndex;

  static const List<NavigationDestination> _destinations =
      <NavigationDestination>[
    NavigationDestination(
      icon: Icon(Icons.auto_awesome_outlined),
      selectedIcon: Icon(Icons.auto_awesome),
      label: '梦境',
    ),
    NavigationDestination(
      icon: Icon(Icons.edit_outlined),
      selectedIcon: Icon(Icons.edit),
      label: '创作',
    ),
    NavigationDestination(
      icon: Icon(Icons.photo_library_outlined),
      selectedIcon: Icon(Icons.photo_library),
      label: '画廊',
    ),
    NavigationDestination(
      icon: Icon(Icons.download_outlined),
      selectedIcon: Icon(Icons.download),
      label: '模型',
    ),
    NavigationDestination(
      icon: Icon(Icons.settings_outlined),
      selectedIcon: Icon(Icons.settings),
      label: '设置',
    ),
  ];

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
                ModelsScreen(controller: _controller, onIndexChanged: _select),
                SettingsScreen(controller: _controller, onIndexChanged: _select),
              ],
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: _select,
              destinations: _destinations,
            ),
          ),
        );
      },
    );
  }
}
