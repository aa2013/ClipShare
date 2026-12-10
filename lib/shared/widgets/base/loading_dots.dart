import 'dart:async';
import 'package:cupertino_ui/cupertino_ui.dart';

class LoadingDots extends StatefulWidget {
  final Widget text;

  const LoadingDots({super.key, required this.text});

  @override
  State<StatefulWidget> createState() {
    return _LoadingDotsState();
  }
}

class _LoadingDotsState extends State<LoadingDots> {
  static const _interval = Duration(milliseconds: 500);

  Timer? _timer;
  int _dots = 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // TickerMode 关闭表示所在页面处于离屏状态，此时停止计时器，避免持续调度帧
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

  /// 启动点号轮换计时器；已启动时不重复创建。
  void _startTimer() {
    if (_timer != null) {
      return;
    }
    _timer = Timer.periodic(_interval, (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _dots = (_dots % 3) + 1;
      });
    });
  }

  /// 停止计时器并释放引用，页面恢复可见时可重新启动。
  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        widget.text,
        SizedBox(
          width: 15,
          child: Text('.' * _dots),
        ),
      ],
    );
  }
}
