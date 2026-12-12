import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_item_config.dart';
import 'package:clipshare/shared/extensions/time_extension.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'quick_bar_config.dart';

part 'quick_bar_config_provider.g.dart';

/// 快捷栏配置（宽屏侧栏与小屏类别快捷区共用）；未写入过或解析失败时回退默认配置。
@Riverpod(keepAlive: true)
Future<QuickBarConfig> quickBarConfig(Ref ref) async {
  final db = await ref.read(appDbProvider.future);
  final stored = await db.configDao.getConfigByKey<QuickBarConfig?>(
    .quickBarConfig,
    null,
    convert: QuickBarConfig.tryParse,
  );
  return stored ?? QuickBarConfig.defaults;
}

/// 保存快捷栏条目：写库后等待配置重建完成再返回。
///
/// 侧栏与小屏快捷区共用同一配置，保存方必须等重建完成，
/// 避免紧随其后的读取拿到旧条目。
Future<void> saveQuickBarItems(
  WidgetRef ref,
  List<QuickBarItemConfig> items,
) async {
  final version = DateTime.now().yyyyMMddHHmmss;
  final config = QuickBarConfig(version: version, items: items);
  final db = await ref.read(appDbProvider.future);
  await db.configDao.addOrUpdate(.quickBarConfig, config.toString());
  final _ = await ref.refresh(quickBarConfigProvider.future);
}
