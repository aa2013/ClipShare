import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/shared/enums/config_key.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'quick_bar_config.dart';

part 'quick_bar_config_provider.g.dart';

/// 侧栏快捷栏配置；未写入过或解析失败时回退默认配置。
@Riverpod(keepAlive: true)
Future<QuickBarConfig> quickBarConfig(Ref ref) async {
  final db = await ref.read(appDbProvider.future);
  final stored = await db.configDao.getConfigByKey<QuickBarConfig?>(
    ConfigKey.quickBarConfig,
    null,
    convert: QuickBarConfig.tryParse,
  );
  return stored ?? QuickBarConfig.defaults;
}
