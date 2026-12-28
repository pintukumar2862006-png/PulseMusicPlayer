import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/pulse_store.dart';
import 'equalizer_controller.dart';
import 'library_controller.dart';
import 'player_controller.dart';
import 'playlists_controller.dart';
import 'pulse_audio_handler.dart';
import 'settings_controller.dart';

/// All providers are overridden in main() with the real instances created
/// at startup.
final Provider<PulseStore> storeProvider =
    Provider<PulseStore>((Ref ref) => throw UnimplementedError());

final Provider<PulseAudioHandler> audioHandlerProvider =
    Provider<PulseAudioHandler>((Ref ref) => throw UnimplementedError());

final ChangeNotifierProvider<SettingsController> settingsProvider =
    ChangeNotifierProvider<SettingsController>(
        (Ref ref) => throw UnimplementedError());

final ChangeNotifierProvider<LibraryController> libraryProvider =
    ChangeNotifierProvider<LibraryController>(
        (Ref ref) => throw UnimplementedError());

final ChangeNotifierProvider<PlayerController> playerProvider =
    ChangeNotifierProvider<PlayerController>(
        (Ref ref) => throw UnimplementedError());

final ChangeNotifierProvider<PlaylistsController> playlistsProvider =
    ChangeNotifierProvider<PlaylistsController>(
        (Ref ref) => throw UnimplementedError());

final ChangeNotifierProvider<EqualizerController> equalizerProvider =
    ChangeNotifierProvider<EqualizerController>(
        (Ref ref) => throw UnimplementedError());
