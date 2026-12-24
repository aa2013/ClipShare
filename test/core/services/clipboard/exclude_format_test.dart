import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/services/clipboard/clipboard_service_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/shared/enums/config_key.dart';
import 'package:clipshare_clipboard_listener/clipboard_manager.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 跳过平台初始化，复用预览格式排除保存逻辑。
class _TestClipboardNotifier extends ClipboardNotifier {
  @override
  Future<void> build() async {}
}

void main() {
  test('隐私格式排除开关写入配置、应用原生状态并等待配置重建', () async {
    final messages = <MethodCall>[];
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel(kChannelName),
      (call) async {
        messages.add(call);
        return true;
      },
    );
    addTearDown(() => messenger.setMockMethodCallHandler(const MethodChannel(kChannelName), null));

    final db = AppDatabase(NativeDatabase.memory());
    final notifier = _TestClipboardNotifier();
    final container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
        clipboardProvider.overrideWith(() => notifier),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    await container.read(appDbProvider.future);
    final initial = await container.read(clipboardSettingsProvider.future);
    expect(initial.isExcludeFormat, isTrue);
    await container.read(clipboardProvider.future);

    await notifier.setExcludeFormat(false);

    expect(container.read(clipboardSettingsProvider).requireValue.isExcludeFormat, isFalse);
    expect(await db.configDao.getConfig(ConfigKey.excludeFormat.name), 'false');
    final enableCalls = messages.where((call) => call.method == kEnableExcludeFormat).toList();
    expect(enableCalls, hasLength(1));
    expect((enableCalls.single.arguments as Map)['enable'], isFalse);
  });
}
