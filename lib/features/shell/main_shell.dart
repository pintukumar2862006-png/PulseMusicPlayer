import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/pulse_colors.dart';
import '../../core/widgets/pulse_bottom_nav.dart';
import '../home/home_screen.dart';
import '../library/library_screen.dart';
import '../search/search_screen.dart';
import '../settings/settings_screen.dart';

/// Pages only change when the drag passes half the screen, and the page
/// springs into place smoothly. Fling speed is ignored on purpose.
class PulsePageScrollPhysics extends ScrollPhysics {
  const PulsePageScrollPhysics({super.parent, this.pageCount = 4});

  final int pageCount;

  static final SpringDescription _spring =
      SpringDescription.withDampingRatio(
    mass: 0.6,
    stiffness: 220,
    ratio: 0.86,
  );

  @override
  PulsePageScrollPhysics applyTo(ScrollPhysics? ancestor) => PulsePageScrollPhysics(
        parent: buildParent(ancestor),
        pageCount: pageCount,
      );

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (position is! PageMetrics) {
      return super.createBallisticSimulation(position, velocity);
    }
    final double page = position.page ?? 0;
    final double base = page.floorToDouble();
    // Move on only when dragged more than half the width.
    double target = (page - base) > 0.5 ? base + 1 : base;
    target = target.clamp(0.0, (pageCount - 1).toDouble());

    final double pixels = target * position.viewportDimension;
    if ((pixels - position.pixels).abs() < 0.5) return null;
    return ScrollSpringSimulation(
      _spring,
      position.pixels,
      pixels,
      0,
      tolerance: toleranceFor(position),
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}

/// Keeps each tab alive so its scroll position and state survive a swipe.
class _KeepAlive extends StatefulWidget {
  const _KeepAlive({required this.child});

  final Widget child;

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive>
    with AutomaticKeepAliveClientMixin<_KeepAlive> {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

/// Bottom navigation shell: Home, Library, Search, Settings in a PageView.
/// The mini player and the pill stay fixed while the pages slide.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final PageController _controller = PageController();
  double _page = 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onPage);
  }

  @override
  void dispose() {
    _controller.removeListener(_onPage);
    _controller.dispose();
    super.dispose();
  }

  void _onPage() {
    final double page = _controller.page ?? 0;
    if (page != _page) setState(() => _page = page);
  }

  void _select(int index) {
    _controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  void _handleBack() {
    // Close the keyboard first.
    if (MediaQuery.of(context).viewInsets.bottom > 0) {
      FocusManager.instance.primaryFocus?.unfocus();
      return;
    }
    // Any other tab goes back to Home.
    if (_page.round() != 0) {
      _select(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    final bool keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    final bool onHome = _page.round() == 0;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: c.isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness:
            c.isDark ? Brightness.light : Brightness.dark,
      ),
      child: PopScope<Object?>(
        // Only Home lets Back leave the app.
        canPop: onHome && !keyboardOpen,
        onPopInvokedWithResult: (bool didPop, Object? result) {
          if (didPop) return;
          _handleBack();
        },
        child: Scaffold(
          extendBody: true,
          body: PageView(
            controller: _controller,
            physics: const PulsePageScrollPhysics(
              parent: ClampingScrollPhysics(),
              pageCount: 4,
            ),
            children: const <Widget>[
              _KeepAlive(child: HomeScreen()),
              _KeepAlive(child: LibraryScreen()),
              _KeepAlive(child: SearchScreen()),
              _KeepAlive(child: SettingsScreen()),
            ],
          ),
          bottomNavigationBar: PulseBottomNav(
            currentPage: _page,
            onSelected: _select,
          ),
        ),
      ),
    );
  }
}
