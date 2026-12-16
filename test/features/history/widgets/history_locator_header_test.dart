import 'package:clipshare/features/history/widgets/locator/history_locator_header.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/widgets/app_bar_back_button.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 挂载定位态头部。
Future<void> _pumpHeader(
  WidgetTester tester, {
  required VoidCallback onBack,
  required VoidCallback onToggleSelection,
  bool selectionEnabled = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
      home: Scaffold(
        body: HistoryLocatorHeader(
          onBack: onBack,
          selectionEnabled: selectionEnabled,
          onToggleSelection: onToggleSelection,
        ),
      ),
    ),
  );
}

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  testWidgets('展示返回按钮、历史定位标题与多选入口，并回传对应动作', (tester) async {
    var backCount = 0;
    var toggleCount = 0;
    await _pumpHeader(
      tester,
      onBack: () => backCount++,
      onToggleSelection: () => toggleCount++,
    );

    expect(find.text(l10n.historyLocateTitle), findsOneWidget);
    expect(find.byType(AppBarBackButton), findsOneWidget);
    final selectButton = find.byWidgetPredicate(
      (widget) =>
          widget is CIconButton &&
          widget.tooltip == l10n.multiSelect &&
          widget.selected == false,
    );
    expect(selectButton, findsOneWidget);

    await tester.tap(find.byType(AppBarBackButton));
    await tester.pump();
    expect(backCount, 1);

    await tester.tap(selectButton);
    await tester.pump();
    expect(toggleCount, 1);
  });

  testWidgets('多选开启时多选入口呈选中态', (tester) async {
    await _pumpHeader(
      tester,
      selectionEnabled: true,
      onBack: () {},
      onToggleSelection: () {},
    );

    final selectButton = tester.widget<CIconButton>(
      find.byWidgetPredicate(
        (widget) => widget is CIconButton && widget.tooltip == l10n.multiSelect,
      ),
    );
    expect(selectButton.selected, isTrue);
  });
}
