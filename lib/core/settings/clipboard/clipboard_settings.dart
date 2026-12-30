import 'package:clipshare_clipboard_listener/enums.dart';

class ClipboardSettings {
  ///来源记录
  final bool sourceRecord;

  ///Android 新数据来后发送广播
  final bool sendBroadcastOnAdd;

  ///Windows 过滤排除格式
  final bool isExcludeFormat;

  ///记录最大长度，超出丢弃
  final int recordMaxLength;

  ///Android 工作模式
  final EnvironmentType workingMode;

  ///Android 剪贴板监听方式
  final ClipboardListeningWay listeningWay;

  ///采集到图片后是否自动识别文字；默认关闭，避免未安装模型时反复产生失败
  final bool autoOcrImage;

  const ClipboardSettings({
    this.sourceRecord = false,
    this.sendBroadcastOnAdd = false,
    this.isExcludeFormat = true,
    this.recordMaxLength = 200000,
    this.workingMode = EnvironmentType.none,
    this.listeningWay = ClipboardListeningWay.logs,
    this.autoOcrImage = false,
  });
}
