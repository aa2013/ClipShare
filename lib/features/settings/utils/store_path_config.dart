import 'package:clipshare/core/database/dao/config_dao.dart';
import 'package:clipshare/core/settings/app_paths/app_paths_provider.dart';
import 'package:clipshare/shared/enums/config_key.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 存储路径配置的"未配置"值。
///
/// 写入该值等价于清除自定义路径，[appPathsProvider] 会回退到平台默认目录。
const unsetStorePath = '';

/// 写入存储路径类配置项并等待 [appPathsProvider] 重建完成。
///
/// 存储路径只在 [appPathsProvider] 构建时从数据库读取，写库后若只重建
/// [syncSettingsProvider]（其中不含路径字段），设置页展示与各服务读取到的
/// 仍是启动时的旧路径，只有重启才会生效。因此这里必须等待 appPaths 重建，
/// 按 AGENTS 4.7 使用 `await refresh(future)` 而非 `invalidate`。
///
/// [key] 仅接受文件/图片存储路径类配置项；传 [unsetStorePath] 表示恢复平台默认。
Future<void> saveStorePath(
  WidgetRef ref,
  ConfigDao configDao,
  ConfigKey key,
  String path,
) async {
  await configDao.addOrUpdate(key, path);
  final _ = await ref.refresh(appPathsProvider.future);
}
