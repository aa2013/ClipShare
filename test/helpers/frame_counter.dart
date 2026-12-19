import 'package:flutter_test/flutter_test.dart';

/// 帧计数器：只统计排水期间跑掉的帧。
class FrameCounter {
  var _counting = false;
  var frames = 0;

  /// 持久帧回调无法移除，注册后常驻，靠 [_counting] 控制是否计数。
  FrameCounter(WidgetTester tester) {
    tester.binding.addPersistentFrameCallback((_) {
      if (_counting) {
        frames++;
      }
    });
  }

  /// 把排队中的帧全部跑完，返回本次跑掉的帧数。
  Future<int> flush(WidgetTester tester) async {
    final before = frames;
    _counting = true;
    await tester.pumpAndSettle();
    _counting = false;
    return frames - before;
  }
}
