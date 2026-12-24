part of 'forward_server_provider.dart';

///收到中转心跳
void _onForwardPing(ForwardServerNotifier self) {
  self._lastForwardServerPingTime = DateTime.now();
}

///不允许文件同步
Future<void> _onForwardFileSyncNotAllowed(BuildContext context) async {
  await dialogManager.tips(
    context,
    text: l10n.forwardServerNotAllowedSendFile,
    title: l10n.sendFailed,
  );
}

///中转检测；[context] 为空时仍执行检测失败关闭逻辑，但跳过界面提示。
Future<void> _onForwardCheck(ForwardServerNotifier self, BuildContext? context, Map<String, dynamic> data) async {
  if (!data.containsKey('result')) {
    if (context != null) {
      await dialogManager.tips(
        context,
        text: '${l10n.forwardServerUnknownResult}:\n ${data.toString()}',
        title: l10n.forwardServerConnectFailed,
      );
    }
    unawaited(self.disableForwardAfterCheckFailure());
    return;
  }
  final result = data['result'];
  if (result == 'success') {
    return;
  }
  unawaited(self.disableForwardAfterCheckFailure());
  if (context != null) {
    await dialogManager.tips(
      context,
      text: result,
      title: l10n.forwardServerConnectFailed,
    );
  }
}

///中转连接请求
void _onForwardRequestConnect(ForwardServerNotifier self, Map<String, dynamic> data) {
  final targetId = data['sender'];
  unawaited(self.manualConnectByForward(targetId));
}

///收到中转服务版本信息
void _onForwardVersion(ForwardServerNotifier self, Map<String, dynamic> data) {
  final version = data['version']?.toString();
  self._appStateNotifier.updateTransportServerVersion(version ?? '');
}
