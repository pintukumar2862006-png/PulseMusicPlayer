import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/theme/pulse_colors.dart';
import '../../core/widgets/pulse_widgets.dart';
import '../../services/library_controller.dart';
import '../../services/player_controller.dart';
import '../../services/providers.dart';
import '../shell/main_shell.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  String? _message;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() async {
      await ref.read(libraryProvider).loadCache();
    });
  }

  Future<void> _scan() async {
    final LibraryController library = ref.read(libraryProvider);
    setState(() => _message = null);

    final ScanOutcome outcome = await library.scan();
    if (!mounted) return;

    switch (outcome) {
      case ScanOutcome.success:
        await _openLibrary();
      case ScanOutcome.empty:
        setState(() => _message =
            'No music found on this phone. Copy some songs to your storage and scan again.');
      case ScanOutcome.denied:
        setState(() => _message =
            'Pulse needs audio permission to read the songs on this phone.');
      case ScanOutcome.permanentlyDenied:
        setState(() => _message =
            'Audio permission is blocked. Open settings and allow music and audio access.');
      case ScanOutcome.failed:
        setState(() => _message = library.error ?? 'Scan failed. Please try again.');
    }
  }

  Future<void> _openLibrary() async {
    final LibraryController library = ref.read(libraryProvider);
    if (!library.loaded) await library.loadCache();
    final PlayerController player = ref.read(playerProvider);
    await player.restoreSession();
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const MainShell()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    final LibraryController library = ref.watch(libraryProvider);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              SizedBox(width: double.infinity, height: 0),
              const Spacer(flex: 3),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: 1),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOut,
                builder: (BuildContext context, double value, Widget? child) {
                  return Opacity(
                    opacity: value,
                    child: Transform.scale(scale: 0.9 + value * 0.1, child: child),
                  );
                },
                child: PulseOrb(size: 148),
              ),
              const SizedBox(height: 42),
              Column(
                children: <Widget>[
                  Text(
                    'THE NEXT',
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2.4,
                      color: c.textPrimary,
                    ),
                  ),
                  Text(
                    'HUMAN',
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2.4,
                      color: c.accent,
                    ),
                  ),
                  Text(
                    'RHYTHM',
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2.4,
                      color: c.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Your music. No internet needed.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 12.5,
                  color: c.textSecondary,
                ),
              ),
              const Spacer(flex: 3),
              if (library.scanning) ...<Widget>[
                Text(
                  library.total == 0
                      ? 'Reading your library...'
                      : 'Scanning ${library.scanned} of ${library.total}',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 12,
                    color: c.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: 180,
                  child: LinearProgressIndicator(
                    minHeight: 2,
                    backgroundColor: c.border,
                    valueColor: AlwaysStoppedAnimation<Color>(c.accent),
                    value: library.total == 0
                        ? null
                        : (library.scanned / library.total).clamp(0.0, 1.0),
                  ),
                ),
              ] else
                PulsePillButton(
                  label: 'SCAN MY MUSIC',
                  height: 48,
                  onTap: _scan,
                ),
              if (library.songs.isNotEmpty && !library.scanning) ...<Widget>[
                const SizedBox(height: 14),
                TextButton(
                  onPressed: _openLibrary,
                  child: Text(
                    'Continue with ${library.songs.length} songs',
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: c.textSecondary,
                    ),
                  ),
                ),
              ],
              if (_message != null) ...<Widget>[
                const SizedBox(height: 18),
                Text(
                  _message!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 12,
                    height: 1.5,
                    color: c.textSecondary,
                  ),
                ),
                if (_message!.contains('settings'))
                  TextButton(
                    onPressed: openAppSettings,
                    child: Text(
                      'Open settings',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: c.accent,
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 26),
            ],
          ),
        ),
      ),
    );
  }
}
