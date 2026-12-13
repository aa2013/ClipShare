import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/widgets/drop_veil.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('拖入提示层展示松手文案', (tester) async {
    l10n = AppLocalizationsEn();
    await tester.pumpWidget(
      MaterialApp(
        theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
        home: const Scaffold(
          body: SizedBox(
            width: 384,
            height: 679,
            child: DropVeil(),
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.upload_file), findsOneWidget);
    expect(find.text(l10n.dropToSend), findsOneWidget);
    expect(find.text(l10n.dropMultipleHint), findsOneWidget);
  });
}
