import 'package:clipshare/core/services/transport/socket/forward/forward_server_provider.dart';
import 'package:clipshare/core/services/transport/socket/session/session_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 跳过真实会话心跳与连接资源初始化的会话服务替身。
class _TestSessionNotifier extends SessionNotifier {
  @override
  void build() {}
}

/// 记录中转控制连接断开调用。
class _RecordingForwardServer extends ForwardServerNotifier {
  var disconnectCalls = 0;

  @override
  bool build() => false;

  @override
  Future<void> disConnectForwardServer() async {
    disconnectCalls++;
  }
}

void main() {
  test('断开全部连接时同时关闭中转控制连接，仅未配对时不关闭', () {
    final forward = _RecordingForwardServer();
    final session = _TestSessionNotifier();
    final container = ProviderContainer(
      overrides: [
        forwardServerProvider.overrideWith(() => forward),
        sessionProvider.overrideWith(() => session),
      ],
    );
    addTearDown(container.dispose);
    final notifier = container.read(sessionProvider.notifier);

    notifier.disconnectAllConnections(true);
    expect(forward.disconnectCalls, 0);

    notifier.disconnectAllConnections();
    expect(forward.disconnectCalls, 1);
  });
}
