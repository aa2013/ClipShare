import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/platform/desktop/window/popup_window/popup_window_slot.dart';
import 'package:clipshare/core/platform/desktop/window/popup_window/popup_windows_provider.dart';
import 'package:clipshare/features/popup_window/widgets/tray_menu_window.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/enums/popup_window/popup_kind.dart';
import 'package:clipshare/shared/widgets/base/app_scroll_behavior.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/scheduler.dart' show SchedulerPhase, SchedulerBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 记录真实菜单上报的客户区尺寸与上报时的调度阶段，隔离原生窗口创建。
class _RecordingPopupWindows extends PopupWindows {
  final sizes = <Size>[];
  final phases = <SchedulerPhase>[];

  @override
  Map<PopupKind, PopupWindowSlot> build() => const {};

  @override
  void applyTrayMenuSize(Size size) {
    sizes.add(size);
    phases.add(SchedulerBinding.instance.schedulerPhase);
  }
}

/// 构建桌面菜单宿主；[child] 可替换为受高度限制的通用菜单。
Widget _buildHost(Widget child, {_RecordingPopupWindows? windows}) {
  return ProviderScope(
    overrides: [
      if (windows != null) popupWindowsProvider.overrideWith(() => windows),
    ],
    child: MaterialApp(
      theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
      scrollBehavior: const AppScrollBehavior(),
      home: child,
    ),
  );
}

/// 按 Windows 客户区的整数物理像素舍入方式应用菜单请求尺寸。
Future<void> _applyNativeSize(WidgetTester tester, Size size) async {
  final dpr = tester.view.devicePixelRatio;
  tester.view.physicalSize = Size((size.width * dpr).roundToDouble(), (size.height * dpr).roundToDouble());
  await tester.pumpAndSettle();
}

void main() {
  final windowsVariant = TargetPlatformVariant.only(TargetPlatform.windows);

  setUp(() {
    l10n = AppLocalizationsEn();
  });

  test('托盘菜单失焦门控随首次焦点状态变化', () {
    var focusedSinceShown = false;
    expect(PopupWindowSlot.shouldIgnoreBlur(.trayMenu, focusedSinceShown), isTrue);
    focusedSinceShown = true;
    expect(PopupWindowSlot.shouldIgnoreBlur(.trayMenu, focusedSinceShown), isFalse);
    focusedSinceShown = false;
    expect(PopupWindowSlot.shouldIgnoreBlur(.trayMenu, focusedSinceShown), isTrue);
    expect(PopupWindowSlot.shouldIgnoreBlur(.history, false), isFalse);
    expect(PopupWindowSlot.shouldIgnoreBlur(.send, false), isFalse);
  });

  test('历史弹窗显示时不抢焦点，其余弹窗显示后聚焦', () {
    expect(PopupKind.history.autoFocusOnShow, isFalse);
    expect(PopupKind.send.autoFocusOnShow, isTrue);
    expect(PopupKind.trayMenu.autoFocusOnShow, isTrue);
  });

  testWidgets('托盘菜单默认窗口高度容纳两项菜单而不产生滚动范围', (tester) async {
    await tester.pumpWidget(
      _buildHost(
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox.fromSize(
            size: defaultTrayMenuWindowSize,
            child: CContextMenuPanel(
              onDismiss: () {},
              entries: const [
                CMenuEntry.item(label: 'Show main window'),
                CMenuEntry.separator(),
                CMenuEntry.item(label: 'Exit'),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final position = tester.state<ScrollableState>(find.byType(Scrollable)).position;
    expect(defaultTrayMenuWindowSize.height, 85);
    expect(position.viewportDimension, 73);
    expect(position.maxScrollExtent, 0);
  }, variant: windowsVariant);

  for (final dpr in [1.0, 1.25, 1.5, 1.75, 2.0]) {
    testWidgets('真实托盘菜单在 DPR=$dpr 的原生尺寸往返后没有滚动范围', (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.devicePixelRatio = dpr;
      await _applyNativeSize(tester, defaultTrayMenuWindowSize);
      final windows = _RecordingPopupWindows();
      await tester.pumpWidget(_buildHost(const TrayMenuWindow(), windows: windows));
      await tester.pumpAndSettle();

      // 125% 下未对齐的 85 逻辑像素落成 106 物理像素，真实视口只剩 84.8。
      if (dpr == 1.25) {
        final before = tester.state<ScrollableState>(find.byType(Scrollable)).position;
        expect(before.viewportDimension, closeTo(72.8, 1e-9));
        expect(before.maxScrollExtent, closeTo(0.2, 1e-9));
      }
      final requested = windows.sizes.single;
      expect(requested.height, (85 * dpr).ceilToDouble() / dpr);
      expect(requested.width * dpr, closeTo((requested.width * dpr).roundToDouble(), 1e-9));
      // 原生窗口尺寸变更同步驱动新帧，必须在调度器空闲时上报。
      expect(windows.phases.single, SchedulerPhase.idle);
      await _applyNativeSize(tester, requested);

      final position = tester.state<ScrollableState>(find.byType(Scrollable)).position;
      expect(position.viewportDimension, greaterThanOrEqualTo(73));
      expect(position.maxScrollExtent, 0);
      expect(windows.sizes, hasLength(1));
    }, variant: windowsVariant);
  }

  testWidgets('托盘菜单跨 DPI 后重新对齐且不随客户区重测而缩窄', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    await _applyNativeSize(tester, defaultTrayMenuWindowSize);
    final windows = _RecordingPopupWindows();
    await tester.pumpWidget(_buildHost(const TrayMenuWindow(), windows: windows));
    await tester.pumpAndSettle();
    final natural = windows.sizes.single;
    await _applyNativeSize(tester, natural);

    for (final dpr in [1.25, 1.5, 1.75, 1.0]) {
      tester.view.devicePixelRatio = dpr;
      await tester.pumpAndSettle();
      final requested = windows.sizes.last;
      expect(requested.width, (natural.width * dpr).ceilToDouble() / dpr);
      expect(requested.height, (natural.height * dpr).ceilToDouble() / dpr);
      await _applyNativeSize(tester, requested);
      final position = tester.state<ScrollableState>(find.byType(Scrollable)).position;
      expect(position.maxScrollExtent, 0);
    }
    expect(windows.sizes, hasLength(5));
  }, variant: windowsVariant);

  testWidgets('受限高度的通用长菜单仍然可以滚动', (tester) async {
    await tester.pumpWidget(
      _buildHost(
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 200,
            height: 85,
            child: CContextMenuPanel(
              onDismiss: () {},
              entries: List.generate(10, (index) => CMenuEntry.item(label: 'Item $index')),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final position = tester.state<ScrollableState>(find.byType(Scrollable)).position;
    expect(position.viewportDimension, 73);
    expect(position.maxScrollExtent, greaterThan(0));
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -50));
    await tester.pumpAndSettle();
    expect(position.pixels, greaterThan(0));
  }, variant: windowsVariant);
}
