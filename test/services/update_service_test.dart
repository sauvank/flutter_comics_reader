import 'package:comic_reader_app/services/update_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('comicstream/play_update');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void mockPlay(Future<Object?> Function() checkUpdate) {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'isInstalledFromPlay') return true;
      return checkUpdate();
    });
  }

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('Play install: no update when Play has none, whatever GitHub says',
      () async {
    mockPlay(() async => {'available': false});
    final info = await UpdateService().checkUpdate();
    expect(info!.hasUpdate, isFalse);
    expect(info.fromPlayStore, isTrue);
  });

  test('Play install: update offered by Play is reported', () async {
    mockPlay(() async => {'available': true, 'versionCode': 999});
    final info = await UpdateService().checkUpdate();
    expect(info!.hasUpdate, isTrue);
    expect(info.latestVersion, contains('999'));
    expect(info.directDownloadUrl, isNull);
  });

  test('Play install: a Play error never falls back to GitHub', () async {
    mockPlay(() async => throw PlatformException(code: 'play_unavailable'));
    expect(await UpdateService().checkUpdate(), isNull);
  });
}
