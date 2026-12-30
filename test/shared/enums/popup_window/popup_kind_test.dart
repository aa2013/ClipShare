import 'package:clipshare/shared/enums/popup_window/popup_kind.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PopupKind 失焦关闭策略', () {
    test('外部点击监听与不激活显示一一对应', () {
      for (final kind in PopupKind.values) {
        expect(
          kind.usesOutsideClickWatch,
          !kind.autoFocusOnShow,
          reason: '${kind.name} 的关闭来源应与显示方式一致',
        );
      }
    });

    test('历史弹窗不抢焦点，靠外部点击监听关闭', () {
      expect(PopupKind.history.autoFocusOnShow, isFalse);
      expect(PopupKind.history.usesOutsideClickWatch, isTrue);
    });

    test('文件发送与托盘菜单激活显示，靠原生失焦事件关闭', () {
      expect(PopupKind.send.autoFocusOnShow, isTrue);
      expect(PopupKind.send.usesOutsideClickWatch, isFalse);
      expect(PopupKind.trayMenu.autoFocusOnShow, isTrue);
      expect(PopupKind.trayMenu.usesOutsideClickWatch, isFalse);
    });
  });
}
