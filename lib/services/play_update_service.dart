import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What Google Play offers to this device, on the track it is subscribed to.
class PlayUpdateStatus {
  final bool available;
  final int? versionCode;

  const PlayUpdateStatus({required this.available, this.versionCode});
}

/// Android bridge to Play Core. GitHub releases are usually ahead of the
/// version Play serves, so they say nothing about a Play installation.
class PlayUpdateService {
  static const _channel = MethodChannel('comicstream/play_update');

  /// Whether Google Play installed the app; false for a sideloaded APK.
  static Future<bool> isInstalledFromPlay() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    return await _channel.invokeMethod<bool>('isInstalledFromPlay') ?? false;
  }

  /// Throws a [PlatformException] when Play cannot answer.
  static Future<PlayUpdateStatus> check() async {
    final data = await _channel.invokeMapMethod<String, dynamic>('checkUpdate');
    return PlayUpdateStatus(
      available: data?['available'] as bool? ?? false,
      versionCode: data?['versionCode'] as int?,
    );
  }
}
