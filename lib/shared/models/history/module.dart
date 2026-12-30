import 'package:clipshare/shared/constants/version_constants.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/models/app/version.dart';
import 'package:clipshare/shared/utils/log.dart';

enum Module {
  unknown(moduleName: '未知'),
  device(moduleName: '设备管理'),
  tag(moduleName: '标签管理'),
  history(moduleName: '历史记录'),
  @Deprecated('no longer use')
  rules(moduleName: '规则设置'),
  rule(moduleName: '规则管理'),
  scriptModule(moduleName: '脚本模块'),
  script(moduleName: '脚本'),
  historyTop(moduleName: '历史记录置顶'),
  historySource(moduleName: '历史记录来源'),
  historyOcr(moduleName: '历史记录OCR'),
  appInfo(moduleName: 'App信息');

  const Module({required this.moduleName});

  final String moduleName;

  /// 该模块同步能力所需的对端最低版本；为空表示不限制对端版本。
  ///
  /// 低于该版本的对端不认识模块与字段，直接推送只会产生无意义的解析失败。
  AppVersion? get minPeerVersion => switch (this) {
    .historyOcr => ocrSyncMinPeerVersion,
    _ => null,
  };

  static Module getValue(String name) => Module.values.firstWhere(
    (e) => e.moduleName == name || e.name.equalsIgnoreCase(name),
    orElse: () {
      logger.debug('Module', "key '$name' unknown");
      return .unknown;
    },
  );
}
