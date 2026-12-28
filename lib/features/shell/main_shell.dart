import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/pulse_colors.dart';
import '../../core/widgets/pulse_bottom_nav.dart';
import '../home/home_screen.dart';
import '../library/library_screen.dart';
import '../search/search_screen.dart';
import '../settings/settings_screen.dart';

/// Bottom navigation shell: Home, Library, Search, Settings.
/// The body runs behind the navigation shape, so the page stays visible
/// and tappable outside it.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  void _select(int index) {
    if (_index == index) return;
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: c.isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness:
            c.isDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        extendBody: true,
        body: IndexedStack(
          index: _index,
          children: const <Widget>[
            HomeScreen(),
            LibraryScreen(),
            SearchScreen(),
            SettingsScreen(),
          ],
        ),
        bottomNavigationBar: PulseBottomNav(
          currentIndex: _index,
          onSelected: _select,
        ),
      ),
    );
  }
}
