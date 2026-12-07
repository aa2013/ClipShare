import 'package:flutter/animation.dart';

/// 设备发现按钮的旋转动画。
///
/// 每轮发现换一种旋转方向；`AnimationController.repeat()` 会从当前相位继续，
/// 因此换向时若只翻转 tween 方向，旋转角度会瞬间变成相反数（跳变 2 倍当前相位）。
/// 这里在换向前把控制器相位映射到对侧，使新方向在切换瞬间给出的角度保持不变。
class DiscoveryRotationAnimation {
  /// 一圈旋转的周期。
  static const _defaultPeriod = Duration(seconds: 4);

  DiscoveryRotationAnimation({
    required TickerProvider vsync,
    Duration period = _defaultPeriod,
  }) : _controller = AnimationController(vsync: vsync, duration: period) {
    _animation = _createAnimation();
  }

  final AnimationController _controller;

  /// 当前是否为反向旋转（turns 由 1 递减到 0）。
  var _reversed = false;

  late Animation<double> _animation;

  /// 驱动 RotationTransition 的 turns 动画。
  Animation<double> get animation => _animation;

  /// 开始旋转；已开始过时切换方向，并从当前角度继续。
  void start() {
    // 新 tween 在相位 1 - value 处给出的角度与当前角度相同，换向不产生视觉跳变。
    _controller.value = 1.0 - _controller.value;
    _reversed = !_reversed;
    _animation = _createAnimation();
    _controller.repeat();
  }

  /// 停止旋转并复位到初始角度。
  void stop() {
    _controller.stop();
    _controller.reset();
  }

  void dispose() {
    _controller.dispose();
  }

  /// 正向 tween 为 0→1、反向为 1→0；两端都落在整圈上，周期回绕本身不产生跳变。
  Animation<double> _createAnimation() {
    return Tween<double>(
      begin: _reversed ? 1.0 : 0.0,
      end: _reversed ? 0.0 : 1.0,
    ).animate(_controller);
  }
}
