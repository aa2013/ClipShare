import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/services/transport/socket/forward/forward_server_provider.dart';
import 'package:clipshare/core/services/transport/storage/storage_provider.dart';
import 'package:clipshare/core/settings/forward/forward_settings_provider.dart';
import 'package:clipshare/features/settings/utils/forward_actions.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeStorageNotifier extends StorageNotifier {
  var reconnectWsCount = 0;

  @override
  void build() {}

  @override
  Future<void> reconnectWs() async {
    reconnectWsCount++;
  }
}

class _FakeForwardServerNotifier extends ForwardServerNotifier {
  var disposeCount = 0;

  @override
  bool build() {
    ref.onDispose(() => disposeCount++);
    return false;
  }
}

void main() {
  test('根路径按段边界归一化，子目录不算根路径', () {
    expect(isRootStorageBaseDir('/'), isTrue);
    expect(isRootStorageBaseDir(' // '), isTrue);
    expect(isRootStorageBaseDir('/clipshare'), isFalse);
    expect(isRootStorageBaseDir('clipshare/'), isFalse);
  });

  testWidgets('保存通知服务地址后刷新配置并重连 WebSocket，不重建中转控制连接', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final storage = _FakeStorageNotifier();
    final forwardServer = _FakeForwardServerNotifier();
    final container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
        storageProvider.overrideWith(() => storage),
        forwardServerProvider.overrideWith(() => forwardServer),
      ],
    );
    addTearDown(container.dispose);
    final initialSettings = (await tester.runAsync(() async {
      await container.read(appDbProvider.future);
      return container.read(forwardSettingsProvider.future);
    }))!;
    final forwardSub = container.listen(forwardServerProvider, (_, _) {});
    addTearDown(forwardSub.close);

    late WidgetRef widgetRef;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, child) {
              widgetRef = ref;
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    await tester.runAsync(() => saveNotificationServerAddress(widgetRef, 'ws://127.0.0.1:19527'));

    final updated = container.read(forwardSettingsProvider).requireValue;
    expect(updated.notificationServer, 'ws://127.0.0.1:19527');
    expect(updated.notificationServer, isNot(initialSettings.notificationServer));
    expect(storage.reconnectWsCount, 1);
    expect(forwardServer.disposeCount, 0);
  });
}
