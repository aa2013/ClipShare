import 'dart:async';

import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'device_card.dart';
import 'device_platform_icon.dart';

/// 发现列表为空时的扫描占位卡：平台图标轮播 + 名称/平台名骨架。
class DeviceScanCard extends StatefulWidget {
  const DeviceScanCard({super.key});

  @override
  State<DeviceScanCard> createState() => _DeviceScanCardState();
}

class _DeviceScanCardState extends State<DeviceScanCard> {
  /// 平台图标轮播间隔。
  static const _cycleInterval = 2000;

  /// 设备名称骨架宽度。
  static const _namePlaceholderWidth = 128.0;

  /// 设备名称骨架高度。
  static const _namePlaceholderHeight = 14.0;

  /// 平台名骨架宽度。
  static const _platformPlaceholderWidth = 72.0;

  /// 平台名骨架高度。
  static const _platformPlaceholderHeight = 12.0;

  static final List<IconData> _cycleIcons = devicePlatformIconData.values.toList(growable: false);

  Timer? _timer;
  var _iconIndex = 0;

  IconData get _currentIcon => _cycleIcons[_iconIndex % _cycleIcons.length];

  /// 启动轮播；已启动时不重复创建。
  void _startTimer() {
    if (_timer != null) {
      return;
    }
    _timer = Timer.periodic(_cycleInterval.ms, (_) {
      if (!mounted) {
        return;
      }
      setState(() => _iconIndex++);
    });
  }

  /// 停止轮播并释放引用。
  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 页面离屏或窗口不可见时停止计时器，避免持续调度帧。
    if (TickerMode.valuesOf(context).enabled) {
      _startTimer();
    } else {
      _stopTimer();
    }
  }

  @override
  void dispose() {
    _stopTimer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.cSpacings;
    return ExcludeSemantics(
      child: CCard(
        child: Row(
          children: [
            DevicePlatformIcon(
              iconData: _currentIcon,
              isConnected: false,
            ),
            SizedBox(width: sp.sp3),
            // 两行骨架贴信息区上下两端，与真实卡片的两行信息位置一致。
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: deviceCardInfoMinHeight),
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CSkeleton(
                    width: _namePlaceholderWidth,
                    height: _namePlaceholderHeight,
                  ),
                  CSkeleton(
                    width: _platformPlaceholderWidth,
                    height: _platformPlaceholderHeight,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
