import 'dart:convert';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/script/script_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/features/history/utils/history_card_layout.dart';
import 'package:clipshare/features/history/widgets/card/history_card.dart';
import 'package:clipshare/features/history/widgets/card/history_card_content.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/history_notifier_fakes.dart';

/// 1x1 transparent PNG bytes.
const _tinyPngBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+ip1sAAAAASUVORK5CYII=';

History _item({
  int id = 1,
  required String content,
  HistoryContentType type = HistoryContentType.text,
}) {
  return testHistory(
    id: id,
    content: content,
    type: type,
  );
}

Future<void> _pumpCard(
  WidgetTester tester,
  Widget child, {
  double width = 248,
  double textScale = 1.0,
}) async {
  final container = ProviderContainer(
    overrides: [
      deviceProvider.overrideWith(FakeDeviceNotifier.new),
      tagProvider.overrideWith(FakeTagNotifier.new),
      scriptsProvider.overrideWith(FakeScriptsNotifier.new),
    ],
  );
  addTearDown(container.dispose);
  await container.read(deviceProvider.future);
  await container.read(tagProvider.future);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Scaffold(
            body: Center(
              child: SizedBox(width: width, child: child),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  testWidgets('renders notification image instead of SizedBox.shrink', (tester) async {
    final withImg = _item(
      type: HistoryContentType.notification,
      content: jsonEncode({
        'title': 'New alert',
        'content': 'Image attached',
        'img': _tinyPngBase64,
      }),
    );
    await _pumpCard(tester, HistoryCardContent(history: withImg));
    expect(find.byType(Image), findsOneWidget);

    final withoutImg = _item(
      id: 2,
      type: HistoryContentType.notification,
      content: jsonEncode({
        'title': 'Text only',
        'content': 'No image here',
      }),
    );
    await _pumpCard(tester, HistoryCardContent(history: withoutImg));
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('scales card height and avoids overflow at 1.42x Windows text scale', (tester) async {
    const scale = 1.42;
    final samples = [
      _item(id: 1, content: 'Short English clipboard snippet'),
      _item(id: 2, content: '推送到 HUMANMUSIC 体验主窗口布局与长文本显示是否会被截断'),
      _item(
        id: 3,
        content: 'A much longer clipboard entry spanning multiple lines so we can verify '
            'LayoutBuilder dynamically limits maxLines under high Windows text scaling.',
      ),
    ];

    for (final item in samples) {
      await _pumpCard(
        tester,
        Builder(
          builder: (context) {
            final height = historyTextCardHeight(context);
            expect(height, greaterThanOrEqualTo(160));
            return SizedBox(
              height: height,
              child: HistoryCard(
                history: item,
                onMenuSelected: (_) {},
              ),
            );
          },
        ),
        width: 248,
        textScale: scale,
      );
      expect(tester.takeException(), isNull);
      final contentSize = tester.getSize(find.byType(HistoryCardContent));
      expect(contentSize.height, greaterThanOrEqualTo(24));
    }
  });
}
