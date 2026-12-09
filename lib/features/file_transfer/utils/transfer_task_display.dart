import 'package:clipshare/core/services/transport/file/enums/file_transfer_state.dart';
import 'package:clipshare/core/services/transport/file/models/file_transfer_task.dart';

/// 传输任务状态排序权重：进行中优先，完成项沉底。
int transferTaskStateOrder(FileTransferState state) {
  return switch (state) {
    .transferring => 0,
    .pending => 1,
    .error => 2,
    .canceled => 3,
    .done => 4,
  };
}

/// 传输任务展示排序：先按状态分组，同状态按设备名排序。
int compareTransferTask(FileTransferTask a, FileTransferTask b) {
  final byState = transferTaskStateOrder(a.state).compareTo(
    transferTaskStateOrder(b.state),
  );
  if (byState != 0) {
    return byState;
  }
  return a.devName.compareTo(b.devName);
}

/// 任务展示名：只取协议文件名末段，避免长目录路径挤掉名称。
String transferTaskDisplayName(FileTransferTask task) {
  return task.fileName.split(RegExp(r'[/\\]')).last;
}
