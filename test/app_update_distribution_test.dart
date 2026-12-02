import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/app_install_helper.dart';
import 'package:lumo_lernen/core/app_update_service.dart';

class _ChannelInstaller extends AppInstallHelper {
  const _ChannelInstaller(this.channel);
  final AppDistribution channel;

  @override
  Future<AppDistribution> distribution() async => channel;

  @override
  Future<bool> canInstall() async =>
      throw StateError('APK permission was queried');

  @override
  Future<bool> requestInstallPermission() async =>
      throw StateError('Unknown-source settings were opened');

  @override
  Future<bool> install(String apkPath) async =>
      throw StateError('APK installer was called');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final oldFamilyRelease = AppUpdateInfo(
    available: true,
    currentBuildNumber: 2020,
    latestBuildNumber: 9999,
    releaseUrl: Uri.parse(
        'https://github.com/Ullmann27/lumo-lernen/releases/tag/build-9999'),
    apkUrl: Uri.parse(
        'https://github.com/Ullmann27/lumo-lernen/releases/download/build-9999/Lumo.apk'),
    releaseName: 'Previously loaded family update',
    commitSha: '',
  );

  for (final channel in [
    AppDistribution.play,
    AppDistribution.samsung,
    AppDistribution.unavailable,
  ]) {
    test('$channel checks and downloads never contact the APK endpoint',
        () async {
      final service = AppUpdateService(installer: _ChannelInstaller(channel));
      await HttpOverrides.runZoned(() async {
        final info = await service.checkLatest();
        expect(info.distribution, channel);
        expect(info.available, isFalse);
        expect(info.hasUsableDownload, isFalse);
        if (channel == AppDistribution.play) {
          expect(info.managedByPlay, isTrue);
          expect(info.error, isNull);
          expect(info.releaseUrl, AppUpdateService.playStoreUrl);
        } else if (channel == AppDistribution.samsung) {
          expect(info.managedBySamsung, isTrue);
          expect(info.managedByPlay, isFalse);
          expect(info.error, isNull);
          expect(info.releaseUrl.toString(), isEmpty);
          expect(info.releaseName, 'Aktualisierungen über den Galaxy Store');
        } else {
          expect(info.error, isNotNull);
          expect(info.releaseUrl.toString(), isEmpty);
        }
        final result = await service.downloadAndInstall(oldFamilyRelease);
        expect(result.success, isFalse);
        expect(result.needsPermission, isFalse);
        expect(result.error, isNotEmpty);
      },
          createHttpClient: (_) =>
              throw StateError('APK network request attempted'));
    });
  }

  test('unknown channel also rejects the browser APK fallback', () async {
    const service = AppUpdateService(
        installer: _ChannelInstaller(AppDistribution.unavailable));
    expect(await service.openUpdate(oldFamilyRelease), isFalse);
  });

  test(
    'Samsung keeps every update action local even with stale store URLs',
    () async {
      const service = AppUpdateService(
        installer: _ChannelInstaller(AppDistribution.samsung),
      );
      var launchCalls = 0;
      var httpClients = 0;
      const launcher = MethodChannel('plugins.flutter.io/url_launcher');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(launcher, (call) async {
        launchCalls++;
        throw StateError('Samsung must not invoke an external launcher');
      });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(launcher, null),
      );
      final oldPlayRelease = AppUpdateInfo(
        available: true,
        currentBuildNumber: 2020,
        latestBuildNumber: 9999,
        releaseUrl: AppUpdateService.playStoreUrl,
        apkUrl: Uri(),
        releaseName: 'Previously loaded Play update',
        commitSha: '',
        distribution: AppDistribution.play,
      );
      await HttpOverrides.runZoned(
        () async {
          final current = await service.checkLatest();
          for (final info in [oldFamilyRelease, oldPlayRelease, current]) {
            expect(await service.openUpdate(info), isFalse);
            final result = await service.downloadAndInstall(info);
            expect(result.success, isFalse);
            expect(result.needsPermission, isFalse);
            expect(result.error, AppUpdateService.samsungUpdateInstructions);
          }
        },
        createHttpClient: (_) {
          httpClients++;
          throw StateError('Samsung must not construct an update HTTP client');
        },
      );
      expect(httpClients, 0);
      expect(launchCalls, 0);
    },
  );

  test('Play browser fallback opens only the canonical store listing',
      () async {
    const service =
        AppUpdateService(installer: _ChannelInstaller(AppDistribution.play));
    final opened = <String>[];
    const launcher = MethodChannel('plugins.flutter.io/url_launcher');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(launcher, (call) async {
      if (call.method == 'launch') {
        opened.add((call.arguments as Map)['url'] as String);
        return true;
      }
      return false;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(launcher, null));
    expect(await service.openUpdate(oldFamilyRelease), isTrue);
    expect(opened, [AppUpdateService.playStoreUrl.toString()]);
    expect(AppUpdateService.playStoreUrl.queryParameters['id'],
        'dev.ullmann.lumo.lumo_lernen');
  });
}
