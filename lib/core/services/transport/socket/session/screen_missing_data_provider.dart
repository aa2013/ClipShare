import 'dart:async';

import 'package:clipshare/core/platform/channels/android/android_channel_provider.dart';
import 'package:clipshare/core/platform/channels/android/events/screen_opened_event.dart';
import 'package:clipshare/core/services/transport/socket/session/session_provider.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'screen_missing_data_provider.g.dart';

/// 亮屏补数触发服务：屏幕亮起时向在线已配对设备请求缺失数据。
///
/// 只覆盖"设备仍在线"的场景；断连设备在重连成功路径里已会补数，
/// 因此这里最多多发一次 reqMissingData，不会造成重复落库。
/// 是否启用由 [SessionNotifier.requestMissingData] 无参形式统一按
/// autoSyncMissingData 判定，本服务不做重复门控。
@Riverpod(keepAlive: true)
class ScreenMissingDataNotifier extends _$ScreenMissingDataNotifier {
  static const tag = 'ScreenMissingData';

  StreamSubscription<ScreenEvent>? _screenEventsSubscription;

  SessionNotifier get _session => ref.read(sessionProvider.notifier);

  AndroidChannelNotifier get _androidChannel => ref.read(androidChannelProvider.notifier);

  @override
  void build() {
    _screenEventsSubscription = _androidChannel.screenEvents.listen(_onScreenEvent);
    ref.onDispose(_dispose);
  }

  void _dispose() {
    _screenEventsSubscription?.cancel();
  }

  /// 屏幕事件处理：仅亮屏触发补数，解锁与息屏不重复请求
  void _onScreenEvent(ScreenEvent event) {
    if (event is! ScreenOpenedEvent) {
      return;
    }
    unawaited(_requestMissingData());
  }

  /// 发起补数请求。
  ///
  /// 会话可能在快照与发送之间断开，[SessionNotifier.requestMissingData]
  /// 会抛出 DeviceNotConnectedException；亮屏是后台触发，失败只记日志，
  /// 避免未捕获异步异常影响运行时。
  Future<void> _requestMissingData() async {
    logger.debug(tag, 'screen opened, request missing data');
    try {
      await _session.requestMissingData();
    } catch (error, stackTrace) {
      logger.debug(tag, 'request missing data failed: $error $stackTrace');
    }
  }
}
