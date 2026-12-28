import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/pulse_colors.dart';
import '../../core/widgets/pulse_widgets.dart';
import '../../services/library_controller.dart';
import '../../services/player_controller.dart';
import '../../services/playlists_controller.dart';
import '../../services/providers.dart';
import '../../services/settings_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PulseColors c = context.colors;
    final SettingsController settings = ref.watch(settingsProvider);
    final LibraryController library = ref.watch(libraryProvider);
    final PlayerController player = ref.watch(playerProvider);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 170),
        children: <Widget>[
          Text(
            'Settings',
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 18),
          _SettingRow(
            title: 'Sleep timer',
            subtitle: 'Stop after',
            value: '${settings.sleepTimerMinutes} min',
            onTap: () => _pickSleepTimer(context, ref, settings, player),
          ),
          _SettingRow(
            title: 'Crossfade',
            subtitle: 'Smooth transition',
            value: settings.crossfadeSeconds == 0
                ? 'Off'
                : '${settings.crossfadeSeconds} s',
            onTap: () => _pickCrossfade(context, ref, settings),
          ),
          _SettingRow(
            title: 'Gapless playback',
            subtitle: 'No silence',
            trailing: _PulseSwitch(
              value: settings.gapless,
              onChanged: settings.setGapless,
            ),
          ),
          _SettingRow(
            title: 'Theme',
            subtitle: 'Appearance',
            value: settings.themeLabel,
            onTap: () => _pickTheme(context, ref, settings),
          ),
          _SettingRow(
            title: 'Scan folders',
            subtitle: 'Choose music sources',
            value: settings.scanFolders.isEmpty
                ? 'All folders'
                : '${settings.scanFolders.length} chosen',
            onTap: () => _pickFolders(context, ref, settings, library),
          ),
          _SettingRow(
            title: 'Hide short audio',
            subtitle: 'Under 30 seconds',
            trailing: _PulseSwitch(
              value: settings.hideShortAudio,
              onChanged: (bool value) async {
                await settings.setHideShortAudio(value);
                await library.scan();
              },
            ),
          ),
          _SettingRow(
            title: 'Headset controls',
            subtitle: 'Buttons and gestures',
            trailing: _PulseSwitch(
              value: settings.headsetControls,
              onChanged: settings.setHeadsetControls,
            ),
          ),
          _SettingRow(
            title: 'Backup playlists',
            subtitle: 'Export or restore a file',
            onTap: () => _pickBackup(context, ref),
          ),
          const SizedBox(height: 26),
          Center(
            child: Text(
              'Pulse · offline music player',
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 11.5,
                color: c.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickSleepTimer(
    BuildContext context,
    WidgetRef ref,
    SettingsController settings,
    PlayerController player,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext sheetContext) {
        final PulseColors c = sheetContext.colors;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Text(
                  'Stop playback after',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
              ),
              for (final int minutes in <int>[15, 30, 45, 60])
                ListTile(
                  dense: true,
                  title: Text(
                    '$minutes minutes',
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 13.5,
                      color: c.textPrimary,
                    ),
                  ),
                  trailing: minutes == settings.sleepTimerMinutes
                      ? Icon(Icons.check_rounded, size: 18, color: c.accent)
                      : null,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    settings.setSleepTimerMinutes(minutes);
                    player.startSleepTimer(minutes);
                  },
                ),
              ListTile(
                dense: true,
                title: Text(
                  'Turn off timer',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 13.5,
                    color: c.accent,
                  ),
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  player.cancelSleepTimer();
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickCrossfade(
      BuildContext context, WidgetRef ref, SettingsController settings) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext sheetContext) {
        final PulseColors c = sheetContext.colors;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Text(
                  'Crossfade length',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
              ),
              for (final int seconds in <int>[0, 3, 5, 8, 10])
                ListTile(
                  dense: true,
                  title: Text(
                    seconds == 0 ? 'Off' : '$seconds seconds',
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 13.5,
                      color: c.textPrimary,
                    ),
                  ),
                  trailing: seconds == settings.crossfadeSeconds
                      ? Icon(Icons.check_rounded, size: 18, color: c.accent)
                      : null,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    settings.setCrossfadeSeconds(seconds);
                  },
                ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickTheme(
      BuildContext context, WidgetRef ref, SettingsController settings) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext sheetContext) {
        final PulseColors c = sheetContext.colors;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Text(
                  'Theme',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
              ),
              for (final ThemeMode mode in <ThemeMode>[
                ThemeMode.dark,
                ThemeMode.light,
                ThemeMode.system,
              ])
                ListTile(
                  dense: true,
                  title: Text(
                    switch (mode) {
                      ThemeMode.dark => 'Dark',
                      ThemeMode.light => 'Light',
                      ThemeMode.system => 'System',
                    },
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 13.5,
                      color: c.textPrimary,
                    ),
                  ),
                  trailing: mode == settings.themeMode
                      ? Icon(Icons.check_rounded, size: 18, color: c.accent)
                      : null,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    settings.setThemeMode(mode);
                  },
                ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickFolders(
    BuildContext context,
    WidgetRef ref,
    SettingsController settings,
    LibraryController library,
  ) async {
    final List<String> available = library.sortedKeys(library.folders);
    final Set<String> selected = settings.scanFolders.toSet();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        final PulseColors c = sheetContext.colors;
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setSheetState) {
            return SafeArea(
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.7,
                child: Column(
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                      child: Text(
                        'Scan folders',
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        children: <Widget>[
                          for (final String folder in available)
                            CheckboxListTile(
                              dense: true,
                              value: selected.contains(folder),
                              activeColor: c.accent,
                              checkColor: Colors.white,
                              title: Text(
                                folder,
                                style: TextStyle(
                                  fontFamily: 'Montserrat',
                                  fontSize: 13,
                                  color: c.textPrimary,
                                ),
                              ),
                              subtitle: Text(
                                '${library.folders[folder]!.length} songs',
                                style: TextStyle(
                                  fontFamily: 'Montserrat',
                                  fontSize: 11,
                                  color: c.textSecondary,
                                ),
                              ),
                              onChanged: (bool? value) {
                                setSheetState(() {
                                  if (value == true) {
                                    selected.add(folder);
                                  } else {
                                    selected.remove(folder);
                                  }
                                });
                              },
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
                      child: PulsePillButton(
                        label: 'SAVE AND RESCAN',
                        expand: true,
                        height: 44,
                        onTap: () async {
                          Navigator.of(sheetContext).pop();
                          await settings.setScanFolders(selected.toList());
                          await library.scan();
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _pickBackup(BuildContext context, WidgetRef ref) async {
    final PlaylistsController playlists = ref.read(playlistsProvider);
    await showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext sheetContext) {
        final PulseColors c = sheetContext.colors;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Text(
                  'Backup playlists',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
              ),
              ListTile(
                dense: true,
                leading: Icon(Icons.upload_file_rounded,
                    size: 20, color: c.textSecondary),
                title: Text(
                  'Export all playlists',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 13.5,
                    color: c.textPrimary,
                  ),
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  playlists.shareBackup();
                },
              ),
              ListTile(
                dense: true,
                leading: Icon(Icons.file_download_outlined,
                    size: 20, color: c.textSecondary),
                title: Text(
                  'Restore from a file',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 13.5,
                    color: c.textPrimary,
                  ),
                ),
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  final int added = await playlists.restoreBackup();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        added == 0
                            ? 'No playlists were restored.'
                            : 'Restored $added playlists.',
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.title,
    required this.subtitle,
    this.value,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 11.5,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) trailing!,
            if (value != null) ...<Widget>[
              Text(
                value!,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right_rounded,
                  size: 18, color: c.textSecondary),
            ],
            if (value == null && trailing == null)
              Icon(Icons.chevron_right_rounded,
                  size: 18, color: c.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _PulseSwitch extends StatelessWidget {
  const _PulseSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    return Switch(
      value: value,
      onChanged: onChanged,
      thumbColor: WidgetStateProperty.resolveWith<Color>(
        (Set<WidgetState> states) =>
            states.contains(WidgetState.selected) ? Colors.white : c.textSecondary,
      ),
      trackColor: WidgetStateProperty.resolveWith<Color>(
        (Set<WidgetState> states) =>
            states.contains(WidgetState.selected) ? c.accent : c.border,
      ),
      trackOutlineColor: WidgetStateProperty.all<Color>(Colors.transparent),
    );
  }
}
