import 'package:clipshare/features/history/widgets/copy_icon_button.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/foundation.dart' show debugDefaultTargetPlatformOverride;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  testWidgets('默认尺寸保持 sm 与原图标大小', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await tester.pumpWidget(_wrap(CopyIconButton(onClick: () {})));

    final button = tester.widget<CIconButton>(find.byType(CIconButton));
    expect(button.size, CIconButtonSize.sm);
    expect(tester.getSize(find.byType(CIconButton)), const Size(28, 28));
    expect(tester.getSize(find.byType(Icon)), const Size(16, 16));
  });

  testWidgets('xs 尺寸与说明按钮对齐', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await tester.pumpWidget(_wrap(CopyIconButton(onClick: () {}, size: .xs)));

    final button = tester.widget<CIconButton>(find.byType(CIconButton));
    expect(button.size, CIconButtonSize.xs);
    expect(tester.getSize(find.byType(CIconButton)), const Size(24, 24));
    expect(tester.getSize(find.byType(Icon)), const Size(14, 14));
  });
}
