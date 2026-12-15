import 'package:clipshare/shared/models/app/version.dart';
import 'package:clipshare/shared/widgets/app_version_label.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('展示版本号并在开启时附带 Beta 徽标', (tester) async {
    await tester.pumpWidget(_wrap(
      const AppVersionLabel(version: 'v1.5.5', betaInfo: BetaInfo(true, '2.0.0', 2026121501)),
    ));
    expect(find.text('v1.5.5'), findsOneWidget);
    expect(find.text('Beta'), findsOneWidget);
  });

  testWidgets('关闭 Beta 时只展示版本号', (tester) async {
    await tester.pumpWidget(_wrap(
      const AppVersionLabel(version: 'v1.5.5', betaInfo: BetaInfo(false, '2.0.0', 2026121501)),
    ));
    expect(find.text('v1.5.5'), findsOneWidget);
    expect(find.text('Beta'), findsNothing);
  });

  testWidgets('版本为空时整体不占位，也不展示 Beta 徽标', (tester) async {
    await tester.pumpWidget(_wrap(
      const AppVersionLabel(version: '', betaInfo: BetaInfo(true, '2.0.0', 2026121501)),
    ));
    expect(find.text('Beta'), findsNothing);
    expect(find.text(''), findsNothing);
  });
}
