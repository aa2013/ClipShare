import 'package:clipshare/app_title_layout.dart';
import 'package:clipshare/core/platform/desktop/multi_window/multi_window_args_provider.dart';
import 'package:clipshare/core/platform/desktop/multi_window/multi_window_config_provider.dart';
import 'package:clipshare/core/platform/desktop/multi_window/multi_window_config_state.dart';
import 'package:clipshare/core/platform/desktop/window/window_control_provider.dart';
import 'package:clipshare/core/platform/desktop/window/window_control_state.dart';
import 'package:clipshare/core/runtime/app_state/app_state.dart';
import 'package:clipshare/core/runtime/app_state/app_state_provider.dart';
import 'package:clipshare/features/debug/widgets/debug_screen_toggle_button.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/enums/multi_window/multi_window_tag.dart';
import 'package:clipshare/shared/models/desktop_multi_window_args.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 可调整大小的窗口控制状态，让标题栏渲染完整控制按钮组。
class _ResizableWindowControlNotifier extends WindowControlNotifier {
  @override
  WindowControlState build() => const WindowControlState(
    resizable: true,
    minimizable: true,
    maximizable: true,
    closeable: true,
  );
}

/// 默认多窗口配置，避开子窗口消息服务。
class _DefaultMultiWindowConfigNotifier extends MultiWindowConfigNotifier {
  @override
  MultiWindowConfigState build() => const MultiWindowConfigState();
}

/// 隔离网络监听，只提供初始化状态。
class _AppStateNotifier extends AppStateNotifier {
  @override
  AppState build() => const AppState();
}

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  /// 构建标题栏宿主；[viewportWidth] 控制按钮读取到的宽窄形态，
  /// [childWindow] 为 true 时模拟子窗口启动参数。
  Widget buildApp({
    double viewportWidth = 1000,
    bool childWindow = false,
  }) {
    return ProviderScope(
      overrides: [
        windowControlProvider.overrideWith(_ResizableWindowControlNotifier.new),
        appStateProvider.overrideWith(_AppStateNotifier.new),
        if (childWindow) ...[
          multiWindowArgsProvider.overrideWithValue(
            DesktopMultiWindowArgs.init(
              title: 'History',
              tag: MultiWindowTag.history,
              themeMode: ThemeMode.light,
              autoClosePopupOnBlur: false,
              selfDeviceGuid: 'self',
              locale: const Locale('zh'),
            ),
          ),
          multiWindowConfigProvider.overrideWith(_DefaultMultiWindowConfigNotifier.new),
        ],
      ],
      child: MaterialApp(
        theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(size: Size(viewportWidth, 700)),
            child: const AppTitleBarLayout(
              title: [Text('ClipShare')],
              child: SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('debug 主窗口在窗口控制按钮旁提供大小屏切换按钮', (tester) async {
    await tester.pumpWidget(buildApp());

    expect(find.byType(DebugScreenToggleButton), findsOneWidget);
    // 宽屏态：图标表示点击后切到小屏
    expect(find.byIcon(MdiIcons.cellphone), findsOneWidget);
    final tooltip = tester.widget<CTooltip>(
      find.descendant(
        of: find.byType(DebugScreenToggleButton),
        matching: find.byType(CTooltip),
      ),
    );
    expect(tooltip.message, l10n.debugToggleScreenSize);
    // 标题栏在 Navigator 浮层之外，必须走自定义浮层宿主。
    expect(tooltip.overlayResolver, isNotNull);
  });

  testWidgets('小屏态切换按钮显示回到大屏的图标', (tester) async {
    await tester.pumpWidget(buildApp(viewportWidth: 500));

    expect(find.byType(DebugScreenToggleButton), findsOneWidget);
    expect(find.byIcon(MdiIcons.monitor), findsOneWidget);
  });

  testWidgets('子窗口标题栏不提供大小屏切换按钮', (tester) async {
    await tester.pumpWidget(buildApp(childWindow: true));

    expect(find.byType(AppTitleBarLayout), findsOneWidget);
    expect(find.byType(DebugScreenToggleButton), findsNothing);
  });
}
