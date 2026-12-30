import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/transport/file/file_transfer_provider.dart';
import 'package:clipshare/core/services/transport/file/models/pending_transfer_file.dart';
import 'package:clipshare/features/file_transfer/utils/pending_file_resolver.dart';
import 'package:clipshare/shared/constants/version_constants.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'send_compose_provider.g.dart';

/// 新建发送的临时状态：待发文件、选中设备与遮罩开关。
/// 由首页整窗拖拽与文件传输页添加入口共同驱动，遮罩在首页层级展示。
class SendComposeState {
  final bool overlayVisible;
  final List<PendingTransferFile> files;
  final Set<String> selectedDevIds;

  const SendComposeState({
    this.overlayVisible = false,
    this.files = const [],
    this.selectedDevIds = const {},
  });

  SendComposeState copyWith({
    bool? overlayVisible,
    List<PendingTransferFile>? files,
    Set<String>? selectedDevIds,
  }) {
    return SendComposeState(
      overlayVisible: overlayVisible ?? this.overlayVisible,
      files: files ?? this.files,
      selectedDevIds: selectedDevIds ?? this.selectedDevIds,
    );
  }
}

@Riverpod(keepAlive: true)
class SendComposeNotifier extends _$SendComposeNotifier {
  /// 传输任务看板
  FileTransferNotifier get _board => ref.read(fileTransferProvider.notifier);

  /// 设备状态；设备表未加载完成时为 null
  DeviceState? get _deviceState => ref.read(deviceProvider).value;

  /// 本机设备信息；未加载完成时为 null
  LocalDeviceInfo? get _localDeviceInfo => ref.read(localDeviceInfoProvider).value;

  @override
  SendComposeState build() {
    return const SendComposeState();
  }

  /// 打开遮罩；每次进入待发送页面都按默认规则重置设备选中
  void openOverlay() {
    resetToDefaultSelection();
    state = state.copyWith(overlayVisible: true);
  }

  /// 关闭遮罩
  void closeOverlay() {
    state = state.copyWith(overlayVisible: false);
  }

  /// 追加待发文件
  void addFiles(List<PendingTransferFile> files) {
    final existing = state.files;
    final merged = <PendingTransferFile>[...existing];
    final seenPaths = <String>{
      for (final item in existing) item.filePath,
    };
    for (final file in files) {
      if (seenPaths.add(file.filePath)) {
        merged.add(file);
      }
    }
    state = state.copyWith(files: merged);
  }

  /// 移除待发条目
  void removeFile(PendingTransferFile file) {
    state = state.copyWith(
      files: state.files.where((item) => item.filePath != file.filePath).toList(),
    );
  }

  /// 清空待发文件；列表已空时保持状态不变，避免重复通知。
  void clearFiles() {
    if (state.files.isEmpty) {
      return;
    }
    state = state.copyWith(files: []);
  }

  /// 切换设备选中态
  void toggleDevice(String devId) {
    final ids = {...state.selectedDevIds};
    if (!ids.remove(devId)) {
      ids.add(devId);
    }
    state = state.copyWith(selectedDevIds: ids);
  }

  /// 自动选中设备（唯一在线设备场景），幂等
  void selectDevice(String devId) {
    if (state.selectedDevIds.contains(devId)) {
      return;
    }
    state = state.copyWith(selectedDevIds: {...state.selectedDevIds, devId});
  }

  /// 清空选中设备
  void clearDevices() {
    state = state.copyWith(selectedDevIds: {});
  }

  /// 以给定设备集合整体替换选中态，供设备选择弹窗确认时回写。
  void setSelectedDevices(Iterable<String> devIds) {
    state = state.copyWith(selectedDevIds: devIds.toSet());
  }

  /// 弹窗打开时的默认选中：默认不选，仅唯一兼容的在线设备时自动选中它。
  /// 设备表或本机信息尚未加载时保持现状，避免在可读前清掉用户已有的选中。
  void resetToDefaultSelection() {
    final deviceState = _deviceState;
    final localDeviceInfo = _localDeviceInfo;
    if (deviceState == null || localDeviceInfo == null) {
      return;
    }
    final devices = deviceState.getCompatibleOnlinePairedList(
      selfVersion: localDeviceInfo.appVersion,
      selfMinVersion: minVersion,
    );
    final selectedDevIds = devices.length == 1 ? {devices.first.guid} : <String>{};
    state = state.copyWith(selectedDevIds: selectedDevIds);
  }

  /// 把当前待发文件发送到选中设备，文件夹条目先展开为文件明细；
  /// 返回是否至少向一台设备入队。清空待发/选中状态由调用方按场景决定。
  Future<bool> submit() async {
    final files = state.files;
    final selectedDevIds = state.selectedDevIds;
    if (files.isEmpty || selectedDevIds.isEmpty) {
      return false;
    }
    final deviceState = _deviceState;
    final localDeviceInfo = _localDeviceInfo;
    if (deviceState == null || localDeviceInfo == null) {
      return false;
    }
    // 只发送到仍在线、已配对且版本兼容的选中设备，离线或不兼容设备静默跳过。
    final devices = deviceState
        .getCompatibleOnlinePairedList(
          selfVersion: localDeviceInfo.appVersion,
          selfMinVersion: minVersion,
        )
        .where((dev) => selectedDevIds.contains(dev.guid))
        .map(BaseDeviceInfo.fromDevice)
        .toList();
    if (devices.isEmpty) {
      return false;
    }
    final expandedFiles = await expandPendingFiles(files);
    final board = _board;
    for (final device in devices) {
      await board.sendFiles(device, expandedFiles);
    }
    return true;
  }
}
