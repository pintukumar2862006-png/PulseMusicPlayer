import 'package:flutter/material.dart';

import '../data/pulse_store.dart';

/// User preferences, all stored locally with Hive.
class SettingsController extends ChangeNotifier {
  SettingsController(this.store) {
    _load();
  }

  final PulseStore store;

  ThemeMode themeMode = ThemeMode.system;
  int sleepTimerMinutes = 30;
  int crossfadeSeconds = 5;
  bool gapless = true;
  bool hideShortAudio = false;
  bool headsetControls = true;
  List<String> scanFolders = <String>[];
  Map<int, String> lyricsFiles = <int, String>{};

  void _load() {
    themeMode = switch (store.themeModeName) {
      'dark' => ThemeMode.dark,
      'light' => ThemeMode.light,
      _ => ThemeMode.system,
    };
    sleepTimerMinutes = store.sleepTimerMinutes;
    crossfadeSeconds = store.crossfadeSeconds;
    gapless = store.gapless;
    hideShortAudio = store.hideShortAudio;
    headsetControls = store.headsetControls;
    scanFolders = store.scanFolders;
    lyricsFiles = <int, String>{
      for (final MapEntry<String, String> entry in store.loadLyricsMap().entries)
        if (int.tryParse(entry.key) != null)
          int.parse(entry.key): entry.value,
    };
  }

  String get themeLabel => switch (themeMode) {
        ThemeMode.dark => 'Dark',
        ThemeMode.light => 'Light',
        ThemeMode.system => 'System',
      };

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    await store.setSetting(
      'themeMode',
      switch (mode) {
        ThemeMode.dark => 'dark',
        ThemeMode.light => 'light',
        ThemeMode.system => 'system',
      },
    );
    notifyListeners();
  }

  Future<void> setSleepTimerMinutes(int minutes) async {
    sleepTimerMinutes = minutes;
    store.sleepTimerMinutes = minutes;
    notifyListeners();
  }

  Future<void> setCrossfadeSeconds(int seconds) async {
    crossfadeSeconds = seconds;
    store.crossfadeSeconds = seconds;
    notifyListeners();
  }

  Future<void> setGapless(bool value) async {
    gapless = value;
    store.gapless = value;
    notifyListeners();
  }

  Future<void> setHideShortAudio(bool value) async {
    hideShortAudio = value;
    store.hideShortAudio = value;
    notifyListeners();
  }

  Future<void> setHeadsetControls(bool value) async {
    headsetControls = value;
    store.headsetControls = value;
    notifyListeners();
  }

  Future<void> setScanFolders(List<String> folders) async {
    scanFolders = folders;
    store.scanFolders = folders;
    notifyListeners();
  }

  String? lyricsFileFor(int songId) => lyricsFiles[songId];

  Future<void> setLyricsFile(int songId, String path) async {
    lyricsFiles[songId] = path;
    await store.saveLyricsMap(
      lyricsFiles.map((int key, String value) =>
          MapEntry<String, String>('$key', value)),
    );
    notifyListeners();
  }

  Future<void> clearLyricsFile(int songId) async {
    lyricsFiles.remove(songId);
    await store.saveLyricsMap(
      lyricsFiles.map((int key, String value) =>
          MapEntry<String, String>('$key', value)),
    );
    notifyListeners();
  }
}
