import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/services/transport/socket/forward/forward_server_provider.dart';
import 'package:clipshare/core/settings/forward/forward_settings_provider.dart';
import 'package:clipshare/shared/enums/config_key.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 跳过真实连接资源与销毁回调的转发服务替身，复用检测失败关闭逻辑。
class _TestForwardServerNotifier extends ForwardServerNotifier {
  @override
  bool build() => false;
}

void main() {
  test('中转检测失败后关闭中转并刷新内存配置', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
        forwardServerProvider.overrideWith(_TestForwardServerNotifier.new),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    await container.read(appDbProvider.future);
    await db.configDao.addOrUpdate(ConfigKey.enableForward, 'true');
    final initial = await container.read(forwardSettingsProvider.future);
    expect(initial.enable, isTrue);

    final notifier = container.read(forwardServerProvider.notifier);
    await notifier.disableForwardAfterCheckFailure();

    expect(container.read(forwardSettingsProvider).requireValue.enable, isFalse);
    expect(await db.configDao.getConfig(ConfigKey.enableForward.name), 'false');
  });
}
