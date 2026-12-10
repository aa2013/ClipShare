import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/device_registry.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/features/history/widgets/card/history_card.dart';
import 'package:clipshare/features/history/widgets/card/history_card_header.dart';
import 'package:clipshare/features/history/widgets/card/history_card_select_mark.dart';
import 'package:clipshare/features/history/widgets/copy_icon_button.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 历史卡头部依赖设备状态：返回固定本机设备，避免测试触库。
class _FakeDeviceNotifier extends DeviceNotifier {
  @override
  Future<DeviceState> build() async {
    return DeviceState(
      storedDevices: const {},
      discoveryDevices: const {},
      registry: DeviceRegistry(),
      self: const Device(
        guid: 'self',
        devName: 'Self',
        uid: 0,
        type: 'Windows',
        isPaired: true,
      ),
      selfId: 'self',
    );
  }
}

/// 标签状态固定为空，卡片不渲染标签内容。
class _FakeTagNotifier extends TagNotifier {
  @override
  Future<TagState> build() async {
    return const TagState(
      tagsByHisId: <int, Set<String>>{},
      tagNameCount: <String, int>{},
    );
  }
}

History _history() {
  return History(
    id: 1,
    uid: 0,
    time: '2026-12-06 12:00:00',
    content: 'hello',
    type: HistoryContentType.text.value,
    devId: 'dev',
    top: false,
    sync: true,
    size: 5,
  );
}

/// 预取设备/标签数据态后再挂载，避免卡片头部首帧读到加载态。
Future<void> _pump(WidgetTester tester, Widget child) async {
  final container = ProviderContainer(
    overrides: [
      deviceProvider.overrideWith(() => _FakeDeviceNotifier()),
      tagProvider.overrideWith(() => _FakeTagNotifier()),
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
        home: Scaffold(
          body: Center(
            child: SizedBox(width: 360, child: child),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('HistoryCardHeader 多选态', () {
    testWidgets('非多选态展示复制钮且无勾选标记', (tester) async {
      await _pump(tester, HistoryCardHeader(history: _history()));

      expect(find.byType(CopyIconButton), findsOneWidget);
      expect(find.byType(HistoryCardSelectMark), findsNothing);
    });

    testWidgets('多选未选态显示淡圆占位并让位操作钮', (tester) async {
      await _pump(
        tester,
        HistoryCardHeader(history: _history(), selectMode: true),
      );

      expect(find.byType(HistoryCardSelectMark), findsOneWidget);
      expect(find.byIcon(Icons.check), findsNothing);
      expect(find.byType(CopyIconButton), findsNothing);
    });

    testWidgets('多选选中态显示勾', (tester) async {
      await _pump(
        tester,
        HistoryCardHeader(
          history: _history(),
          selectMode: true,
          selected: true,
        ),
      );

      expect(find.byType(HistoryCardSelectMark), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);
    });
  });

  group('HistoryCard 多选态', () {
    testWidgets('选中卡铺品牌淡底且禁用右键菜单', (tester) async {
      await _pump(
        tester,
        HistoryCard(
          history: _history(),
          selectMode: true,
          selected: true,
          onMenuSelected: (_) {},
        ),
      );
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(HistoryCard));
      final colors = context.appColors;
      final card = tester.widget<CCard>(find.byType(CCard));
      // 选中底色取 brand-soft 55%，与原型一致
      expect(card.color, colors.brandSoft.withValues(alpha: 0.55));
      expect(find.byType(HistoryCardSelectMark), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is GestureDetector && widget.onSecondaryTapDown != null,
        ),
        findsNothing,
      );
    });

    testWidgets('未选中卡不铺品牌淡底', (tester) async {
      await _pump(
        tester,
        HistoryCard(
          history: _history(),
          selectMode: true,
          onMenuSelected: (_) {},
        ),
      );
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(HistoryCard));
      final colors = context.appColors;
      final card = tester.widget<CCard>(find.byType(CCard));
      expect(
        card.color,
        isNot(colors.brandSoft.withValues(alpha: 0.55)),
      );
    });
  });
}