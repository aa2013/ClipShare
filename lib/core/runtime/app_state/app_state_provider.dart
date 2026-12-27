import 'dart:async';

import 'package:clipshare/core/runtime/app_state/app_state.dart';
import 'package:clipshare/core/services/transport/events/forward_status_event_provider.dart';
import 'package:clipshare/core/settings/forward/forward_server_status.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_state_provider.g.dart';

/// 运行时配置
@Riverpod(keepAlive: true)
class AppStateNotifier extends _$AppStateNotifier {
  static const tag = 'AppStateNotifier';
  late StreamSubscription _networkListener;

  /// 中转状态广播订阅
  late StreamSubscription<ForwardServerStatus> _forwardStatusListener;

  Timer? _networkChangedTimer;
  final _connectivity = Connectivity();

  ForwardStatusEventNotifier get _forwardStatusEventNotifier => ref.read(forwardStatusEventProvider.notifier);

  @override
  AppState build() {
    _networkListener = _connectivity.onConnectivityChanged.listen(_onNetworkChanged);
    final forwardStatusEvents = _forwardStatusEventNotifier.forwardStatusEvents;
    _forwardStatusListener = forwardStatusEvents.listen(updateForwardServerStatus);
    ref.onDispose(_dispose);
    return const AppState();
  }

  void _dispose() {
    _networkListener.cancel();
    _forwardStatusListener.cancel();
  }

  /// 网络变化回调：connectivity_plus 6+ 上报当前全部活跃网络接口（取首个为代表），
  /// 空列表等价于无网络（ConnectivityResult.none）
  void _onNetworkChanged(List<ConnectivityResult> results) {
    final result = results.isEmpty ? ConnectivityResult.none : results.first;
    _networkChangedTimer?.cancel();
    _networkChangedTimer = Timer(1500.ms, () {
      logger.debug(tag, 'Network changed -> ${result.name}');
      Future.microtask(() {
        update(
          state.copyWith(
            lastNetworkType: state.currentNetworkType,
            currentNetworkType: result,
          ),
        );
      });
    });
  }

  /// 批量覆盖整个运行时配置
  void update(AppState value) {
    state = value;
  }

  /// 更新规则迁移状态
  void updateRulesMigrated(bool value) {
    state = state.copyWith(rulesMigrated: value);
  }

  /// 更新中转服务版本号
  void updateTransportServerVersion(String value) {
    state = state.copyWith(transportServerVersion: value);
  }

  /// 更新当前网络类型
  void updateNetWorkType(ConnectivityResult type) {
    state = state.copyWith(currentNetworkType: type);
  }

  /// 更新是否是小屏幕
  void updateIsSmallScreen(bool value) {
    state = state.copyWith(isSmallScreen: value);
  }

  /// 更新是否正在选择工作模式
  void updateSelectingWorkingMode(bool value) {
    state = state.copyWith(selectingWorkingMode: value);
  }

  /// 更新是否启用多选模式
  void updateEnableMultiSelectionMode(bool value) {
    state = state.copyWith(isEnableMultiSelectionMode: value);
  }

  /// 更新是否鉴权中
  void updateAuthenticating(bool value) {
    state = state.copyWith(authenticating: value);
  }

  /// 更新设备发现状态描述文本
  void updateDeviceDiscoveryStatus(String? value) {
    state = state.copyWith(deviceDiscoveryStatus: value ?? '');
  }

  /// 更新加密密钥
  void updateDhAesKey(String? value) {
    state = state.copyWith(dhAesKey: value);
  }

  /// 更新应用启动初始化状态
  void updateInitStatus(AppInitStatus value) {
    state = state.copyWith(initStatus: value);
  }

  /// 更新是否忽略无障碍权限缺失提示
  void updateIgnoreAccessibility(bool value) {
    state = state.copyWith(ignoreAccessibility: value);
  }

  /// 更新是否忽略 Shizuku 权限缺失提示
  void updateIgnoreShizuku(bool value) {
    state = state.copyWith(ignoreShizuku: value);
  }

  /// 更新中转服务状态
  void updateForwardServerStatus(ForwardServerStatus status) {
    state = state.copyWith(forwardServerStatus: status);
  }
}
