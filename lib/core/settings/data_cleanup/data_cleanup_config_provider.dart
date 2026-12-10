import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'data_cleanup_config.dart';

part 'data_cleanup_config_provider.g.dart';

/// 读取数据清理配置
@Riverpod(keepAlive: true)
class DataCleanupConfigNotifier extends _$DataCleanupConfigNotifier {
  @override
  Future<DataCleanupConfig?> build() async {
    final cfg = await ref.configDaoAsync;
    return cfg.getConfigByKey(.cleanDataConfig, null, convert: DataCleanupConfig.tryParse);
  }
}
