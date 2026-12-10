import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/settings/material/material_effects_settings.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'material_effects_settings_provider.g.dart';

/// 读取全局材质效果偏好；未写入配置时默认两项均开启。
@Riverpod(keepAlive: true)
Future<MaterialEffectsSettings> materialEffectsSettings(Ref ref) async {
  final db = await ref.watch(appDbProvider.future);
  final configDao = db.configDao;
  return MaterialEffectsSettings(
    useBlur: await configDao.getConfigByKey(.useBlurEffect, true),
    useGradient: await configDao.getConfigByKey(.useGradientEffect, true),
  );
}
