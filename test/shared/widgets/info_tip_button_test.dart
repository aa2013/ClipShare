import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/widgets/info_tip_button.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/foundation.dart' show debugDefaultTargetPlatformOverride;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
    home: Scaffold(body: child),
  );
}

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  testWidgets('默认使用 xs 尺寸、蓝灰 info 图标与「说明」tooltip', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await tester.pumpWidget(_wrap(const InfoTipButton(text: '详细说明')));

    final button = tester.widget<CIconButton>(find.byType(CIconButton));
    expect(button.size, CIconButtonSize.xs);
    expect(button.color, Colors.blueGrey);
    expect(button.tooltip, l10n.explain);
    expect((button.icon as Icon).icon, Icons.info_outline);
    expect(tester.getSize(find.byType(CIconButton)), const Size(24, 24));
    expect(tester.getSize(find.byType(Icon)), const Size(14, 14));
  });

  testWidgets('自定义 tooltip 与点击回调', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(
      _wrap(
        InfoTipButton(
          text: '详细说明',
          tooltip: '自定义提示',
          onPressed: () => pressed++,
        ),
      ),
    );

    final button = tester.widget<CIconButton>(find.byType(CIconButton));
    expect(button.tooltip, '自定义提示');

    await tester.tap(find.byType(InfoTipButton));
    await tester.pump();
    expect(pressed, 1);
  });

  testWidgets('点击弹出说明提示弹窗', (tester) async {
    await tester.pumpWidget(_wrap(const InfoTipButton(text: '详细说明')));

    await tester.tap(find.byType(InfoTipButton));
    await tester.pumpAndSettle();
    try {
      expect(find.text('详细说明'), findsOneWidget);
    } finally {
      await dialogManager.closeAll();
      await tester.pumpAndSettle();
    }
  });
}
