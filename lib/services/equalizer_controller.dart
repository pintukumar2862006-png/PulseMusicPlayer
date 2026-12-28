import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../data/pulse_store.dart';
import 'platform_bridge.dart';

/// Equalizer, loudness, bass boost and virtualizer.
/// Bands and frequencies are read from the device, never hardcoded.
class EqualizerController extends ChangeNotifier {
  EqualizerController({
    required this.player,
    required this.equalizer,
    required this.loudness,
    required this.store,
  }) {
    _stateSub = player.playerStateStream.listen((PlayerState state) {
      if (!_ready && state.processingState != ProcessingState.idle) {
        _load();
      }
    });
  }

  final AudioPlayer player;
  final AndroidEqualizer equalizer;
  final AndroidLoudnessEnhancer loudness;
  final PulseStore store;

  StreamSubscription<PlayerState>? _stateSub;

  static const List<String> presetNames = <String>['Custom', 'Rock', 'Pop', 'Bass'];
  static const Map<String, List<double>> presets = <String, List<double>>{
    'Custom': <double>[0, 0, 0, 0, 0],
    'Rock': <double>[4.5, 2.5, -1, 2.5, 4.5],
    'Pop': <double>[-1, 2.5, 4.5, 2.5, -1],
    'Bass': <double>[6, 4, 1, 0, 0],
  };

  bool _ready = false;
  bool available = false;
  double minDb = -15;
  double maxDb = 15;
  List<AndroidEqualizerBand> bands = <AndroidEqualizerBand>[];

  bool enabled = true;
  String preset = 'Custom';
  List<double> gains = <double>[0, 0, 0, 0, 0];
  double bassBoost = 0; // 0..1
  double virtualizer = 0; // 0..1
  double loudnessGain = 0; // dB, 0..6

  Future<void> _load() async {
    if (_ready) return;
    try {
      final AndroidEqualizerParameters params = await equalizer.parameters;
      minDb = params.minDecibels;
      maxDb = params.maxDecibels;
      bands = params.bands;
      _ready = true;
      available = bands.isNotEmpty;

      final raw = store.getEqualizerState();
      enabled = raw['enabled'] as bool? ?? true;
      preset = raw['preset'] as String? ?? 'Custom';
      bassBoost = (raw['bassBoost'] as num?)?.toDouble() ?? 0;
      virtualizer = (raw['virtualizer'] as num?)?.toDouble() ?? 0;
      loudnessGain = (raw['loudness'] as num?)?.toDouble() ?? 0;
      final List<dynamic> savedGains =
          (raw['gains'] as List<dynamic>?) ?? const <dynamic>[];
      gains = List<double>.generate(
        bands.length,
        (int i) => i < savedGains.length
            ? (savedGains[i] as num).toDouble()
            : 0,
      );
      notifyListeners();
      await _apply();
    } catch (error) {
      available = false;
      notifyListeners();
    }
  }

  List<double> _presetGains(String name) {
    final List<double> source = presets[name] ?? presets['Custom']!;
    if (bands.isEmpty) return List<double>.of(source);
    return List<double>.generate(bands.length, (int i) {
      final double position =
          bands.length == 1 ? 0 : i * (source.length - 1) / (bands.length - 1);
      final int low = position.floor();
      final int high = position.ceil();
      if (low == high) return source[low];
      final double t = position - low;
      return source[low] * (1 - t) + source[high] * t;
    });
  }

  Future<void> setEnabled(bool value) async {
    enabled = value;
    notifyListeners();
    await _persist();
    await _apply();
  }

  Future<void> setPreset(String name) async {
    preset = name;
    gains = _presetGains(name);
    notifyListeners();
    await _persist();
    await _apply();
  }

  Future<void> setBandGain(int index, double value) async {
    if (index < 0 || index >= gains.length) return;
    gains[index] = value.clamp(minDb, maxDb);
    preset = 'Custom';
    notifyListeners();
    if (_ready && index < bands.length) {
      await bands[index].setGain(gains[index]);
    }
    await _persist();
  }

  Future<void> setBassBoost(double value) async {
    bassBoost = value.clamp(0, 1);
    notifyListeners();
    await _persist();
    await _apply();
  }

  Future<void> setVirtualizer(double value) async {
    virtualizer = value.clamp(0, 1);
    notifyListeners();
    await _persist();
    await _apply();
  }

  Future<void> setLoudnessGain(double value) async {
    loudnessGain = value.clamp(0, 6);
    notifyListeners();
    await _persist();
    await _apply();
  }

  Future<void> _persist() => store.saveEqualizerState(<String, dynamic>{
        'enabled': enabled,
        'preset': preset,
        'gains': gains,
        'bassBoost': bassBoost,
        'virtualizer': virtualizer,
        'loudness': loudnessGain,
      });

  Future<void> _apply() async {
    if (!_ready) return;
    try {
      await equalizer.setEnabled(enabled);
      for (int i = 0; i < bands.length && i < gains.length; i++) {
        await bands[i].setGain(gains[i]);
      }
      await loudness.setEnabled(enabled && loudnessGain > 0);
      await loudness.setTargetGain(loudnessGain);
      await PulsePlatform.applyAudioEffects(
        sessionId: player.androidAudioSessionId ?? 0,
        bassBoost: enabled ? (bassBoost * 1000).round() : 0,
        virtualizer: enabled ? (virtualizer * 1000).round() : 0,
      );
    } catch (error) {
      // The device refused an effect; keep the UI responsive.
    }
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    super.dispose();
  }
}
