import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Small bridge to the Kotlin side: bass boost, virtualizer and the
/// system delete confirmation for audio files.
class PulsePlatform {
  PulsePlatform._();

  static const MethodChannel _channel =
      MethodChannel('com.itsnopro.pulse/native');

  /// Called when another app opens a music file with Pulse while it runs.
  static Future<void> Function(String uri)? onOpenUri;

  /// A file Pulse was opened with before the UI was ready.
  static final ValueNotifier<String?> pendingUri = ValueNotifier<String?>(null);

  /// Listen for files sent by other apps ("Open with").
  static void listen() {
    _channel.setMethodCallHandler((MethodCall call) async {
      if (call.method == 'openUri') {
        final String? uri = call.arguments as String?;
        if (uri == null) return null;
        final Future<void> Function(String)? handler = onOpenUri;
        if (handler != null) {
          await handler(uri);
        } else {
          pendingUri.value = uri;
        }
      }
      return null;
    });
  }

  /// The file Pulse was started with, if any. Cleared once read.
  static Future<String?> takeLaunchUri() async {
    try {
      return await _channel.invokeMethod<String>('getLaunchUri');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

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
