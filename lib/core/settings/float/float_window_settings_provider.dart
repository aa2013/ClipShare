import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/settings/float/float_window_settings.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'float_window_settings_provider.g.dart';

@Riverpod(keepAlive: true)
Future<FloatWindowSettings> floatWindowSettings(Ref ref) async {
  final db = await ref.read(appDbProvider.future);
  final configDao = db.configDao;
  return FloatWindowSettings(
    enhanceBackgroundKeepAlive: await configDao.getConfigByKey(.enhanceBackgroundKeepAlive, false),
    showHistoryFloat: await configDao.getConfigByKey(.showHistoryFloat, false),
    lockHistoryFloatLoc: await configDao.getConfigByKey(.lockHistoryFloatLoc, false),
    historyFloatHandleWidth: await configDao.getConfigByKey(.historyFloatHandleWidth, 32),
    historyFloatHandleColor: await configDao.getConfigByKey(
      .historyFloatHandleColor,
      defaultHistoryFloatHandleColor,
    ),
    historyFloatHandleApplyAlphaToWholeHandle: await configDao.getConfigByKey(
      .historyFloatHandleApplyAlphaToWholeHandle,
      false,
    ),
    enablePIP: await configDao.getConfigByKey(.enablePIP, false),
  );
}
