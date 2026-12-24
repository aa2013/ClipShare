import 'dart:io';

import 'package:clipshare/core/runtime/app_state/app_state.dart';
import 'package:clipshare/core/runtime/app_state/app_state_provider.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/transport/events/forward_status_event_provider.dart';
import 'package:clipshare/core/services/transport/socket/forward/forward_server_provider.dart';
import 'package:clipshare/core/services/transport/socket/session/session_provider.dart';
import 'package:clipshare/core/settings/forward/forward_server_config.dart';
import 'package:clipshare/core/settings/forward/forward_settings.dart';
import 'package:clipshare/core/settings/forward/forward_settings_provider.dart';
import 'package:clipshare/core/settings/forward/forward_server_status.dart';
import 'package:clipshare/core/settings/forward/forward_way.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/history_notifier_fakes.dart';

/// 跳过系统网络流监听的运行时状态替身。
class _FakeAppStateNotifier extends AppStateNotifier {
  @override
  AppState build() => const AppState();
}

/// 跳过真实销毁回调、复用连接与断开逻辑的中转服务替身。
class _TestForwardServerNotifier extends ForwardServerNotifier {
  @override
  bool build() => false;
}

/// 跳过连接资源初始化的会话服务替身。
class _TestSessionNotifier extends SessionNotifier {
  @override
  void build() {}

  @override
  Future<void> closeForwardSessions() async {}
}

void main() {
  test('主动断开中转时取消在途连接，不会重新挂上控制连接', () async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    final listening = server.listen((socket) => socket.destroy());
    addTearDown(listening.cancel);

    final container = ProviderContainer(
      overrides: [
        forwardSettingsProvider.overrideWith(
          (ref) async => ForwardSettings(
            enable: true,
            way: ForwardWay.server,
            serverConfig: ForwardServerConfig(host: '127.0.0.1', port: server.port),
          ),
        ),
        localDeviceInfoProvider.overrideWith((ref) async => fakeLocalDeviceInfo()),
        appStateProvider.overrideWith(_FakeAppStateNotifier.new),
        sessionProvider.overrideWith(_TestSessionNotifier.new),
        forwardServerProvider.overrideWith(_TestForwardServerNotifier.new),
      ],
    );
    addTearDown(container.dispose);
    await container.read(forwardSettingsProvider.future);
    await container.read(localDeviceInfoProvider.future);
    container.read(appStateProvider);

    final notifier = container.read(forwardServerProvider.notifier);
    final connectFuture = notifier.connectForwardServer();
    await notifier.disConnectForwardServer();
    await connectFuture;

    expect(notifier.connected, isFalse);
  });

  test('断开发生在连接过程中时状态复位为未连接且重连不拿被取消的旧任务', () async {
    // 不可路由地址令首轮 TCP 连接持续挂起，断开时经取消轮询中断在途连接
    final container = ProviderContainer(
      overrides: [
        forwardSettingsProvider.overrideWith(
          (ref) async => ForwardSettings(
            enable: true,
            way: ForwardWay.server,
            serverConfig: ForwardServerConfig(host: '10.255.255.1', port: 1),
          ),
        ),
        localDeviceInfoProvider.overrideWith((ref) async => fakeLocalDeviceInfo()),
        appStateProvider.overrideWith(_FakeAppStateNotifier.new),
        sessionProvider.overrideWith(_TestSessionNotifier.new),
        forwardServerProvider.overrideWith(_TestForwardServerNotifier.new),
      ],
    );
    addTearDown(container.dispose);
    await container.read(forwardSettingsProvider.future);
    await container.read(localDeviceInfoProvider.future);
    container.read(appStateProvider);
    container.read(forwardStatusEventProvider);

    final events = <ForwardServerStatus>[];
    final sub = container.read(forwardStatusEventProvider.notifier).forwardStatusEvents.listen(events.add);
    addTearDown(sub.cancel);

    final notifier = container.read(forwardServerProvider.notifier);
    final firstConnect = notifier.connectForwardServer();
    await notifier.disConnectForwardServer();
    await firstConnect;

    // 断开发生在连接过程中，状态必须复位为未连接，不能停留在 connecting
    expect(events.take(2).toList(), [
      ForwardServerStatus.connecting,
      ForwardServerStatus.disconnected,
    ]);

    // 断开后立即重连拿到全新连接任务并完整走完状态流转，不返回被取消的旧 Future
    await notifier.connectForwardServer();
    // 状态事件经广播流微任务投递，等待末次结论落位
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(events.take(4).toList(), [
      ForwardServerStatus.connecting,
      ForwardServerStatus.disconnected,
      ForwardServerStatus.connecting,
      ForwardServerStatus.disconnected,
    ]);
  });
}
