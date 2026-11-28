import 'package:flutter/material.dart';

import '../state/app_controller.dart';
import 'screens/create_screen.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/models_screen.dart';
import 'screens/settings_screen.dart';
import 'theme/app_theme.dart';

class RandomDreamApp extends StatefulWidget {
  const RandomDreamApp({
    Key? key,
    this.initialIndex = 0,
    this.fontFamily,
  }) : super(key: key);

  /// Starting tab. Defaults to 0; useful for deep links and screenshot tests.
  final int initialIndex;

  /// Optional font family override, used by the screenshot renderer to inject
  /// a CJK face in the headless test environment.
  final String? fontFamily;

  @override
  State<RandomDreamApp> createState() => _RandomDreamAppState();
}

class _RandomDreamAppState extends State<RandomDreamApp> {
  final AppController _controller = AppController();
  late int _index = widget.initialIndex;

  static const List<NavigationDestination> _destinations =
      <NavigationDestination>[
    NavigationDestination(
      icon: Icon(Icons.play_circle_outline),
      selectedIcon: Icon(Icons.play_circle),
      label: '开始',
    ),
    NavigationDestination(
      icon: Icon(Icons.short_text),
      selectedIcon: Icon(Icons.short_text),
      label: '提示词',
    ),
    NavigationDestination(
      icon: Icon(Icons.photo_library_outlined),
      selectedIcon: Icon(Icons.photo_library),
      label: '画廊',
    ),
    NavigationDestination(
      icon: Icon(Icons.inventory_2_outlined),
      selectedIcon: Icon(Icons.inventory_2),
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

  void _select(int index) {
    if (index == _index) {
      return;
    }
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RandomDream',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(fontFamily: widget.fontFamily),
      darkTheme: AppTheme.dark(fontFamily: widget.fontFamily),
      themeMode: ThemeMode.system,
      home: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? _) {
          final AppPalette palette = context.palette;
          return Scaffold(
            backgroundColor: palette.background,
            body: IndexedStack(
              index: _index,
              children: <Widget>[
                HomeScreen(controller: _controller, onIndexChanged: _select),
                CreateScreen(controller: _controller, onIndexChanged: _select),
                HistoryScreen(controller: _controller, onIndexChanged: _select),
                ModelsScreen(controller: _controller, onIndexChanged: _select),
                SettingsScreen(
                    controller: _controller, onIndexChanged: _select),
              ],
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: _select,
              destinations: _destinations,
            ),
          );
        },
      ),
    );
  }
}
