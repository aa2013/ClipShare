import 'dart:async';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/platform/android/android_notification_listener_provider.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 模拟 build 先返回空已安装列表、loadFuture 延迟完成后才填充已安装应用的来源服务。
class _SlowInstalledAppsSourceNotifier extends ClipboardSourceNotifier {
  final gate = Completer<void>();
  final saved = <AppInfo>[];

  static const _installedApp = AppInfo(
    id: 0,
    appId: 'com.demo',
    devId: 'self',
    name: 'Demo App',
    iconB64: 'aW1n',
  );

  @override
  Future<ClipboardSourceState> build() async {
    return const ClipboardSourceState(appInfos: {}, installedApps: {});
  }

  @override
  Future<void> get loadFuture async {
    await gate.future;
    state = const AsyncData(
      ClipboardSourceState(
        appInfos: {},
        installedApps: {'com.demo': _installedApp},
      ),
    );
  }

  @override
  Future<bool> addOrUpdate(AppInfo appInfo, [bool notify = false]) async {
    saved.add(appInfo);
    return true;
  }
}

void main() {
  test('非 Android 平台 loadFuture 在完成初始化后正常返回', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    await container.read(appDbProvider.future);
    await container.read(clipboardSourceProvider.future);
    await container.read(clipboardSourceProvider.notifier).loadFuture.timeout(const Duration(seconds: 1));
  });

  test('通知来源解析等待已安装应用列表加载完成后再匹配来源库', () async {
    final sourceNotifier = _SlowInstalledAppsSourceNotifier();
    final container = ProviderContainer(
      overrides: [
        clipboardSourceProvider.overrideWith(() => sourceNotifier),
      ],
    );
    addTearDown(container.dispose);
    await container.read(clipboardSourceProvider.future);
    final notifier = container.read(androidNotificationListenerProvider.notifier);

    var resolved = false;
    final future = notifier.resolveNotificationSource('com.demo').then((value) {
      resolved = true;
      return value;
    });

    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(resolved, isFalse);

    sourceNotifier.gate.complete();
    final source = await future.timeout(const Duration(seconds: 2));
    expect(source, isNotNull);
    expect(source!.id, 'com.demo');
    expect(source.name, 'Demo App');
    expect(source.iconB64, 'aW1n');
    expect(sourceNotifier.saved.map((e) => e.appId), ['com.demo']);

    expect(await notifier.resolveNotificationSource('com.missing'), isNull);
    expect(await notifier.resolveNotificationSource(null), isNull);
  });
}
