import 'package:clipshare/core/platform/desktop/window/main_window_show_gate.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MainWindowShowGate', () {
    test('拦下主窗口显示并放行其他窗口', () {
      void Function(int)? installedHook;
      final shown = <int>[];
      final gate = MainWindowShowGate(
        setWillShowHook: (hook) {
          installedHook = hook;
        },
        callOriginalShow: (windowId) {
          shown.add(windowId);
          return true;
        },
      );

      gate.install(1);

      expect(installedHook, isNotNull);
      installedHook!(1);
      installedHook!(2);
      expect(shown, [2]);
    });

    test('release 清除钩子后迟到的回调仍按窗口身份处理', () {
      void Function(int)? installedHook;
      final shown = <int>[];
      final gate = MainWindowShowGate(
        setWillShowHook: (hook) {
          installedHook = hook;
        },
        callOriginalShow: (windowId) {
          shown.add(windowId);
          return true;
        },
      );

      gate.install(1);
      final pendingHook = installedHook!;
      gate.release();

      expect(installedHook, isNull);
      // 主窗口被拦截的显示不放行，避免最小化启动时被迟到回调重新显示
      pendingHook(1);
      // 其他窗口被拦截的显示需要补发
      pendingHook(2);
      expect(shown, [2]);

      gate.release();
      expect(installedHook, isNull);
    });

    test('缺少主窗口 id 时不安装钩子', () {
      var installCount = 0;
      final gate = MainWindowShowGate(
        setWillShowHook: (hook) {
          installCount++;
        },
        callOriginalShow: (windowId) => true,
      );

      gate.install(null);
      expect(installCount, 0);
    });
  });
}
