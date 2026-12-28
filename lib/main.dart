import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import 'app.dart';
import 'data/pulse_store.dart';
import 'services/equalizer_controller.dart';
import 'services/library_controller.dart';
import 'services/player_controller.dart';
import 'services/playlists_controller.dart';
import 'services/providers.dart';
import 'services/pulse_audio_handler.dart';
import 'services/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final PulseStore store = await PulseStore.open();

  final AndroidEqualizer equalizer = AndroidEqualizer();
  final AndroidLoudnessEnhancer loudness = AndroidLoudnessEnhancer();
  final AudioPlayer player = AudioPlayer(
    audioPipeline: AudioPipeline(
      androidAudioEffects: <AndroidAudioEffect>[equalizer, loudness],
    ),
  );

  late PulseAudioHandler handler;
  await AudioService.init(
    builder: () {
      handler = PulseAudioHandler(player: player);
      return handler;
    },
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.itsnopro.pulse.channel.audio',
      androidNotificationChannelName: 'Pulse playback',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
      fastForwardInterval: Duration(seconds: 15),
      rewindInterval: Duration(seconds: 15),
    ),
  );
  handler.start();

  final SettingsController settings = SettingsController(store);
  final LibraryController library = LibraryController(store);
  final PlayerController playerController = PlayerController(
    handler: handler,
    store: store,
    library: library,
    settings: settings,
  );
  final PlaylistsController playlists = PlaylistsController(store);
  final EqualizerController equalizerController = EqualizerController(
    player: player,
    equalizer: equalizer,
    loudness: loudness,
    store: store,
  );

  runApp(
    ProviderScope(
      overrides: <Override>[
        storeProvider.overrideWithValue(store),
        audioHandlerProvider.overrideWithValue(handler),
        settingsProvider.overrideWith((Ref ref) => settings),
        libraryProvider.overrideWith((Ref ref) => library),
        playerProvider.overrideWith((Ref ref) => playerController),
        playlistsProvider.overrideWith((Ref ref) => playlists),
        equalizerProvider.overrideWith((Ref ref) => equalizerController),
      ],
      child: const PulseApp(),
    ),
  );
}
