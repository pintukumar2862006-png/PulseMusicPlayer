import 'package:flutter/services.dart';

/// Small bridge to the Kotlin side: bass boost, virtualizer and the
/// system delete confirmation for audio files.
class PulsePlatform {
  PulsePlatform._();

  static const MethodChannel _channel =
      MethodChannel('com.itsnopro.pulse/native');

  /// Apply the extra audio effects on the player's audio session.
  /// Values are 0-1000, as Android expects.
  static Future<void> applyAudioEffects({
    required int sessionId,
    required int bassBoost,
    required int virtualizer,
  }) async {
    try {
      await _channel.invokeMethod<void>('applyAudioEffects', <String, dynamic>{
        'sessionId': sessionId,
        'bassBoost': bassBoost,
        'virtualizer': virtualizer,
      });
    } on MissingPluginException {
      // Effect not available on this build.
    } on PlatformException {
      // The device may not support the effect.
    }
  }

  static Future<void> releaseAudioEffects() async {
    try {
      await _channel.invokeMethod<void>('releaseAudioEffects');
    } on MissingPluginException {
      // ignore
    } on PlatformException {
      // ignore
    }
  }

  /// Ask Android to delete these audio files, showing its own confirmation.
  /// Returns true when the files were deleted.
  static Future<bool> deleteSongs(List<String> uris) async {
    try {
      final bool? result = await _channel.invokeMethod<bool>(
        'deleteSongs',
        <String, dynamic>{'uris': uris},
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
