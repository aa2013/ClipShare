import 'package:clipshare/features/history/utils/history_card_anchor_registry.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 挂载内容区与若干卡片/按钮锚点。
Future<void> _pumpAnchors(
  WidgetTester tester, {
  required GlobalKey boundaryKey,
  required List<Widget> children,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            key: boundaryKey,
            width: 300,
            height: 300,
            child: Stack(clipBehavior: Clip.none, children: children),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

/// 放置一个带锚点的卡片矩形。
Widget _anchorBox({
  required GlobalKey cardKey,
  GlobalKey? actionKey,
  required Rect rect,
}) {
  final action = actionKey == null
      ? null
      : SizedBox(key: actionKey, width: 20, height: 20);
  return Positioned.fromRect(
    rect: rect,
    child: KeyedSubtree(
      key: cardKey,
      child: Align(alignment: Alignment.topRight, child: action),
    ),
  );
}

void main() {
  testWidgets('定位圆心优先取可见按钮，其次可见卡片，最后内容区中心', (tester) async {
    final boundaryKey = GlobalKey();
    final registry = HistoryCardAnchorRegistry();
    const visibleCard = Rect.fromLTWH(40, 50, 120, 80);
    const cardOnly = Rect.fromLTWH(40, 160, 100, 60);
    const outsideCard = Rect.fromLTWH(420, 420, 100, 60);

    await _pumpAnchors(
      tester,
      boundaryKey: boundaryKey,
      children: [
        _anchorBox(
          cardKey: registry.cardKey(1),
          actionKey: registry.actionKey(1),
          rect: visibleCard,
        ),
        _anchorBox(cardKey: registry.cardKey(2), rect: cardOnly),
        _anchorBox(cardKey: registry.cardKey(3), rect: outsideCard),
      ],
    );

    final withAction = registry.measure(1, boundaryKey: boundaryKey);
    // 按钮位于卡片右上角，锚点取按钮中心。
    expect(
      withAction!.origin,
      Offset(visibleCard.right - 10, visibleCard.top + 10),
    );
    expect(withAction.cardRect, visibleCard);

    final cardFallback = registry.measure(2, boundaryKey: boundaryKey);
    expect(cardFallback!.origin, cardOnly.center);
    expect(cardFallback.cardRect, cardOnly);

    final centerFallback = registry.measure(3, boundaryKey: boundaryKey);
    expect(centerFallback!.origin, const Offset(150, 150));
    expect(centerFallback.cardRect, outsideCard);

    final explicitFallback = registry.measure(
      3,
      boundaryKey: boundaryKey,
      fallbackOrigin: const Offset(500, 100),
    );
    expect(explicitFallback!.origin, const Offset(300, 100));
  });

  testWidgets('记录不再挂载时回退内容区中心并清理过期锚点', (tester) async {
    final boundaryKey = GlobalKey();
    final registry = HistoryCardAnchorRegistry();
    await _pumpAnchors(tester, boundaryKey: boundaryKey, children: const []);

    final missing = registry.measure(99, boundaryKey: boundaryKey);
    expect(missing!.origin, const Offset(150, 150));
    expect(missing.cardRect, isNull);

    final cardKey = registry.cardKey(99);
    registry.retainIds({1});
    expect(registry.cardKey(99), isNot(same(cardKey)));
  });
}
