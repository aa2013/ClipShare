import 'package:clipshare_clipboard_listener/enums.dart';

class ClipboardSettings {
  ///来源记录
  final bool sourceRecord;

  ///Android 新数据来后发送广播
  final bool sendBroadcastOnAdd;

  ///Windows 过滤排除格式
  final bool isExcludeFormat;

  ///拦截敏感凭据与密码管理器内容
  final bool enableSensitiveContentFilter;

  ///记录最大长度，超出丢弃
  final int recordMaxLength;

  ///Android 工作模式
  final EnvironmentType workingMode;

  ///Android 剪贴板监听方式
  final ClipboardListeningWay listeningWay;

  const ClipboardSettings({
    this.sourceRecord = false,
    this.sendBroadcastOnAdd = false,
    this.isExcludeFormat = true,
    this.enableSensitiveContentFilter = true,
    this.recordMaxLength = 200000,
    this.workingMode = EnvironmentType.none,
    this.listeningWay = ClipboardListeningWay.logs,
  });
}
