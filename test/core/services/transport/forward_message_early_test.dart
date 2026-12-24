import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/services/transport/enums/forward_msg_type.dart';
import 'package:clipshare/core/services/transport/socket/forward/forward_server_provider.dart';
import 'package:clipshare/core/settings/forward/forward_settings_provider.dart';
import 'package:clipshare/shared/enums/config_key.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 跳过真实连接资源与销毁回调的转发服务替身，复用消息分发逻辑。
class _TestForwardServerNotifier extends ForwardServerNotifier {
  @override
  bool build() => false;
}

void main() {
  test('启动早期导航上下文未就绪时处理中转消息不抛异常且仍处理检测失败', () async {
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
    await container.read(forwardSettingsProvider.future);

    final notifier = container.read(forwardServerProvider.notifier);
    await notifier.handleForwardMessage({'type': ForwardMsgType.ping.name});
    await notifier.handleForwardMessage({'type': ForwardMsgType.fileSyncNotAllowed.name});
    await notifier.handleForwardMessage({'type': ForwardMsgType.check.name, 'result': 'failed'});

    for (var i = 0; i < 50; i++) {
      final enabled = await db.configDao.getConfig(ConfigKey.enableForward.name);
      if (enabled == 'false') {
        break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(await db.configDao.getConfig(ConfigKey.enableForward.name), 'false');
  });
}
