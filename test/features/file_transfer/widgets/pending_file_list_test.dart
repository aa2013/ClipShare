import 'package:clipshare/features/file_transfer/widgets/pending_file_list.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 测试宿主：仅需主题扩展供组件取色。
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

  testWidgets('空态在支持拖拽的平台提示拖拽文件', (tester) async {
    await tester.pumpWidget(_wrap(const PendingFilesEmpty()));
    await tester.pumpAndSettle();
    expect(find.text(l10n.dragFileToSend), findsOneWidget);
    expect(find.text(l10n.chooseFileToSend), findsNothing);
  });

  testWidgets('空态在不支持拖拽的移动端提示选择文件', (tester) async {
    await tester.pumpWidget(_wrap(const PendingFilesEmpty(dragSupported: false)));
    await tester.pumpAndSettle();
    expect(find.text(l10n.chooseFileToSend), findsOneWidget);
    expect(find.text(l10n.dragFileToSend), findsNothing);
  });
}
