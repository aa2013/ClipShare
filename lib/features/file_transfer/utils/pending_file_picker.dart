import 'package:clipshare/features/file_transfer/utils/pending_file_resolver.dart';
import 'package:clipshare/shared/utils/file_util.dart';

/// 打开系统文件选择器并把所选文件解析为待发条目。
///
/// 用户取消选择或没有可选路径时返回 null，调用方无需提示；
/// 否则返回解析结果，其中 [PendingResolveResult.failedCount] 表示无法解析的 uri 数量。
Future<PendingResolveResult?> pickPendingFilesFromSystem() async {
  final picked = await FileUtil.pickFiles();
  final pickedPaths = picked.map((file) => file.path).whereType<String>();
  final paths = pickedPaths.toList(growable: false);
  if (paths.isEmpty) {
    return null;
  }
  return resolvePendingFilesFromPaths(paths);
}
