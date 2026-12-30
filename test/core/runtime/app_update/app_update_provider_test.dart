import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/runtime/app_update/app_update_provider.dart';
import 'package:clipshare/core/runtime/app_update/enums/app_update_check_status.dart';
import 'package:clipshare/core/runtime/app_update/models/app_update_check_result.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/settings/app_update/app_update_settings.dart';
import 'package:clipshare/core/settings/app_update/app_update_settings_provider.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare/shared/constants/version_constants.dart';
import 'package:clipshare/shared/enums/config_key.dart';
import 'package:clipshare/shared/models/app/version.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// 仅提供更新检查实际读取的设备版本。
class _DeviceInfo implements LocalDeviceInfo {
  @override
  AppVersion get appVersion => const AppVersion('1.0', '10');

  /// 未使用的设备字段保持失败，防止测试隐式依赖额外信息。
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// 构造独立依赖容器，避免访问平台插件及真实数据库。
ProviderContainer _container({String? ignored, bool checkBetaUpdate = false, Locale locale = const Locale('zh')}) {
  return ProviderContainer(overrides: [
    localDeviceInfoProvider.overrideWith((ref) async => _DeviceInfo()),
    appUpdateSettingsProvider.overrideWith((ref) async => AppUpdateSettings(
      ignoreUpdateVersion: ignored,
      checkBetaUpdate: checkBetaUpdate,
    )),
    uiLocaleProvider.overrideWithValue(locale),
  ]);
}

/// 构造 beta-info.json 响应，code 为 yyyyMMdd{seq} 序号。
http.Response _betaResponse({int code = 2026122402, String version = '2.0.0-beta', bool enabled = true}) {
  final system = Platform.operatingSystem;
  final key = system[0].toUpperCase() + system.substring(1);
  return http.Response(jsonEncode({
    'enabled': enabled,
    'version': version,
    'date': '2026-12-24',
    'code': code,
    'description': 'Beta 更新说明',
    'downloads': {key: {'url': 'https://example.test/beta.exe'}},
  }), 200, headers: {'content-type': 'application/json; charset=utf-8'});
}

/// 构造带乱序、其他平台、旧版本的远端响应。
http.Response _response({bool empty = false}) {
  final system = Platform.operatingSystem;
  final key = system[0].toUpperCase() + system.substring(1);
  return http.Response(jsonEncode({
    'downloads': {key: {'url': 'https://example.test/app.exe'}},
    'logs': empty ? [] : [
      for (final entry in [('all', '11'), (system, '13'), ('other', '99'), (system, '10')])
        {'platform': entry.$1, 'date': '2026-01-01', 'version': {'name': '1.1', 'code': entry.$2}, 'desc': '更新'},
    ],
  }), 200, headers: {'content-type': 'application/json; charset=utf-8'});
}

/// 验证运行时状态、串行合并及生命周期语义。
void main() {
  test('filters and sorts logs and chooses localized URLs', () async {
    for (final language in ['zh', 'en']) {
      final container = _container(locale: Locale(language));
      final urls = <Uri>[];
      await http.runWithClient(() async {
        final result = await container.read(appUpdateProvider.notifier).checkUpdate();
        expect(result.status, AppUpdateCheckStatus.available);
        expect(result.logs.map((log) => log.version.code), ['13', '11']);
        expect(result.logs.first.desc, '更新');
      }, () => MockClient((request) async {
        urls.add(request.url);
        return _response();
      }));
      expect(urls.single.path.endsWith(language == 'zh' ? 'version-info.json' : 'version-info.en.json'), isTrue);
      container.dispose();
    }
  });

  test('beta update is checked only when enabled and stable is upToDate', () async {
    for (final language in ['zh', 'en']) {
      final container = _container(checkBetaUpdate: true, locale: Locale(language));
      final urls = <Uri>[];
      await http.runWithClient(() async {
        final result = await container.read(appUpdateProvider.notifier).checkUpdate();
        expect(result.status, AppUpdateCheckStatus.available);
        expect(result.logs.single.version.code, '2026122402');
        expect(result.logs.single.version.name, '2.0.0-beta');
        expect(result.logs.single.desc, 'Beta 更新说明');
        expect(result.logs.single.downloadUrl, 'https://example.test/beta.exe');
      }, () => MockClient((request) async {
        urls.add(request.url);
        return request.url.path.endsWith('version-info.json') || request.url.path.endsWith('version-info.en.json')
            ? _response(empty: true)
            : _betaResponse();
      }));
      expect(urls.length, 2);
      expect(urls.last.path.endsWith(language == 'zh' ? 'beta-info.json' : 'beta-info.en.json'), isTrue);
      container.dispose();
    }

    final disabled = _container(checkBetaUpdate: false);
    await http.runWithClient(() async {
      final urls = <Uri>[];
      await http.runWithClient(() async {
        expect((await disabled.read(appUpdateProvider.notifier).checkUpdate()).status, AppUpdateCheckStatus.upToDate);
      }, () => MockClient((request) async {
        urls.add(request.url);
        return _response(empty: true);
      }));
      expect(urls.length, 1);
    }, () => MockClient((_) async => _betaResponse()));
    disabled.dispose();
  });

  test('beta update compares numeric code against betaInfo.code', () async {
    for (final code in [betaInfo.code, betaInfo.code - 1]) {
      final container = _container(checkBetaUpdate: true);
      final urls = <Uri>[];
      await http.runWithClient(() async {
        final result = await container.read(appUpdateProvider.notifier).checkUpdate();
        expect(result.status, AppUpdateCheckStatus.upToDate);
        expect(result.logs, isEmpty);
      }, () => MockClient((request) async {
        urls.add(request.url);
        return request.url.path.endsWith('version-info.json') ? _response(empty: true) : _betaResponse(code: code);
      }));
      expect(urls.length, 2);
      container.dispose();
    }

    final disabledBeta = _container(checkBetaUpdate: true);
    await http.runWithClient(() async {
      final result = await disabledBeta.read(appUpdateProvider.notifier).checkUpdate();
      expect(result.status, AppUpdateCheckStatus.upToDate);
      expect(result.logs, isEmpty);
    }, () => MockClient((request) async {
      return request.url.path.endsWith('version-info.json') ? _response(empty: true) : _betaResponse(enabled: false);
    }));
    disabledBeta.dispose();

    final stableNewer = _container(checkBetaUpdate: true);
    final urls = <Uri>[];
    await http.runWithClient(() async {
      final result = await stableNewer.read(appUpdateProvider.notifier).checkUpdate();
      expect(result.status, AppUpdateCheckStatus.available);
      expect(result.logs.first.version.code, '13');
    }, () => MockClient((request) async {
      urls.add(request.url);
      return request.url.path.endsWith('version-info.json') ? _response() : _betaResponse();
    }));
    expect(urls.length, 1);
    stableNewer.dispose();
  });

  test('coalesces equal force flags and serializes different flags', () async {
    final container = _container(ignored: '13');
    final notifier = container.read(appUpdateProvider.notifier);
    final events = <AppUpdateCheckResult>[];
    final subscription = notifier.events.listen(events.add);
    final gate = Completer<void>();
    var requests = 0;
    await http.runWithClient(() async {
      final first = notifier.checkUpdate();
      final same = notifier.checkUpdate();
      final forced = notifier.checkUpdate(forceCheck: true);
      expect(identical(first, same), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(requests, 1);
      gate.complete();
      expect((await first).status, AppUpdateCheckStatus.ignored);
      final forcedResult = await forced;
      expect(forcedResult.status, AppUpdateCheckStatus.available);
      expect(forcedResult.forceCheck, isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(events.length, 2);
      expect(requests, 2);
    }, () => MockClient((_) async {
      requests++;
      await gate.future;
      return _response();
    }));
    await subscription.cancel();
    container.dispose();
  });

  test('returns upToDate and preserves request failure details', () async {
    final container = _container();
    final notifier = container.read(appUpdateProvider.notifier);
    await http.runWithClient(() async {
      expect((await notifier.checkUpdate()).status, AppUpdateCheckStatus.upToDate);
    }, () => MockClient((_) async => _response(empty: true)));
    final failure = StateError('network failed');
    await http.runWithClient(() async {
      final result = await notifier.checkUpdate();
      expect(result.status, AppUpdateCheckStatus.failed);
      expect(result.error, same(failure));
      expect(result.stackTrace, isNotNull);
    }, () => MockClient((_) async => throw failure));
    container.dispose();
  });

  test('ignoreVersion persists and invalidates cached settings', () async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory()));
    final container = ProviderContainer(overrides: [
      appDbProvider.overrideWith((ref) async => database),
    ]);
    expect((await container.read(appUpdateSettingsProvider.future)).ignoreUpdateVersion, isNull);
    await container.read(appUpdateProvider.notifier).ignoreVersion('13');
    expect(await database.configDao.getConfigByKey(ConfigKey.ignoreUpdateVersion, ''), '13');
    expect((await container.read(appUpdateSettingsProvider.future)).ignoreUpdateVersion, '13');
    container.dispose();
    await database.close();
  });

  test('request timeout returns failed after thirty seconds', () {
    fakeAsync((async) {
      final container = _container();
      AppUpdateCheckResult? result;
      http.runWithClient(() {
        container.read(appUpdateProvider.notifier).checkUpdate().then((value) => result = value);
      }, () => MockClient((_) => Completer<http.Response>().future));
      async.flushMicrotasks();
      async.elapse(const Duration(seconds: 29));
      expect(result, isNull);
      async.elapse(const Duration(seconds: 1));
      expect(result?.status, AppUpdateCheckStatus.failed);
      expect(result?.error, isA<TimeoutException>());
      container.dispose();
      async.flushMicrotasks();
    });
  });

  test('disposal suppresses in-flight completion events', () async {
    final container = _container();
    final notifier = container.read(appUpdateProvider.notifier);
    final events = <AppUpdateCheckResult>[];
    final subscription = notifier.events.listen(events.add);
    final gate = Completer<void>();
    await http.runWithClient(() async {
      final pending = notifier.checkUpdate();
      await Future<void>.delayed(Duration.zero);
      container.dispose();
      gate.complete();
      await pending;
      expect(events, isEmpty);
    }, () => MockClient((_) async {
      await gate.future;
      return _response();
    }));
    await subscription.cancel();
  });
}
