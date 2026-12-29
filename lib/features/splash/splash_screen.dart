import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/theme/pulse_colors.dart';
import '../../core/widgets/pulse_widgets.dart';
import '../../services/library_controller.dart';
import '../../services/player_controller.dart';
import '../../services/platform_bridge.dart';
import '../../services/providers.dart';
import '../shell/main_shell.dart';

/// Splash: the 5 bars of the app icon rise one by one and pulse, then the
/// "Pulse" wordmark fades in and the screen cross-fades to Home.
///
/// First launch asks for audio permission and scans automatically.
/// Later launches open Home instantly from the cached library and rescan
/// silently in the background.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const List<double> _barHeights = <double>[0.52, 0.76, 1.0, 0.76, 0.52];
  static const double _barMaxHeight = 112;
  static const double _barWidth = 18;
  static const double _barGap = 10;

  late final AnimationController _controller;

  bool _busy = false;
  bool _leaving = false;
  String? _message;
  bool _offerSettings = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..forward();
    Future<void>.microtask(_boot);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _boot() async {
    final LibraryController library = ref.read(libraryProvider);
    await library.loadCache();

    if (library.songs.isNotEmpty) {
      // Later launch: the cached library is already there.
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      if (!mounted) return;
      await _openHome();
      // Silent rescan: adds new songs and drops deleted ones.
      library.scan();
      return;
    }

    // First launch: wait for the animation, then ask and scan.
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;
    await _scanNow();
  }

  Future<void> _scanNow() async {
    if (_busy || _leaving) return;
    setState(() {
      _busy = true;
      _message = null;
      _offerSettings = false;
    });

    final LibraryController library = ref.read(libraryProvider);
    final ScanOutcome outcome = await library.scan();
    if (!mounted) return;

    setState(() => _busy = false);

    switch (outcome) {
      case ScanOutcome.success:
      case ScanOutcome.empty:
        await _openHome();
      case ScanOutcome.denied:
        setState(() {
          _message =
              'Pulse needs audio permission to read the music on this phone.';
        });
      case ScanOutcome.permanentlyDenied:
        setState(() {
          _message =
              'Audio permission is blocked. Open settings and allow music and audio.';
          _offerSettings = true;
        });
      case ScanOutcome.failed:
        setState(() {
          _message = library.error ?? 'Scan failed. Please try again.';
        });
    }
  }

  Future<void> _openHome() async {
    if (_leaving) return;
    _leaving = true;

    final LibraryController library = ref.read(libraryProvider);
    if (!library.loaded) await library.loadCache();
    final PlayerController player = ref.read(playerProvider);
    await player.restoreSession();
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, __, ___) => const MainShell(),
        transitionsBuilder: (
          BuildContext context,
          Animation<double> animation,
          Animation<double> secondary,
          Widget child,
        ) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );

    // Opened with a music file from another app? Play it.
    final String? pending = PulsePlatform.pendingUri.value;
    if (pending != null) {
      PulsePlatform.pendingUri.value = null;
      await PulsePlatform.onOpenUri?.call(pending);
    }
  }

  double _barFactor(int index, double t) {
    final double start = index * 0.08;
    const double riseSpan = 0.42;
    double value = 0;
    if (t > start) {
      final double p = ((t - start) / riseSpan).clamp(0.0, 1.0);
      value = Curves.easeOutCubic.transform(p);
    }
    if (t > 0.55) {
      final double q = ((t - 0.55) / 0.45).clamp(0.0, 1.0);
      value *= 1 + 0.10 * math.sin(q * math.pi * 2);
    }
    return value;
  }

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    final LibraryController library = ref.watch(libraryProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            SizedBox(width: double.infinity, height: 0),
            const Spacer(flex: 5),
            AnimatedBuilder(
              animation: _controller,
              builder: (BuildContext context, Widget? child) {
                final double t = _controller.value;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    for (int i = 0; i < _barHeights.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(width: _barGap),
                      Container(
                        width: _barWidth,
                        height: _barMaxHeight *
                            _barHeights[i] *
                            _barFactor(i, t),
                        decoration: BoxDecoration(
                          color: i == 2 ? c.accent : Colors.white,
                          borderRadius: BorderRadius.circular(_barWidth / 2),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
            const SizedBox(height: 26),
            AnimatedBuilder(
              animation: _controller,
              builder: (BuildContext context, Widget? child) {
                final double opacity =
                    ((_controller.value - 0.62) / 0.33).clamp(0.0, 1.0);
                return Opacity(opacity: opacity, child: child);
              },
              child: Text(
                'Pulse',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.6,
                  color: c.textPrimary,
                ),
              ),
            ),
            const Spacer(flex: 6),
            if (_busy || library.scanning)
              Text(
                library.total == 0
                    ? 'Scanning your music...'
                    : 'Scanning ${library.scanned} of ${library.total}',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 12,
                  color: c.textSecondary,
                ),
              ),
            if (_message != null) ...<Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  _message!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 12.5,
                    height: 1.5,
                    color: c.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  PulsePillButton(
                    label: 'ALLOW ACCESS',
                    height: 44,
                    onTap: _scanNow,
                  ),
                  if (_offerSettings) ...<Widget>[
                    const SizedBox(width: 12),
                    PulsePillButton(
                      label: 'OPEN SETTINGS',
                      height: 44,
                      onTap: openAppSettings,
                    ),
                  ],
                ],
              ),
            ],
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
