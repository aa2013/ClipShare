import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/script/script_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/features/history/enums/history_card_menu_action.dart';
import 'package:clipshare/features/history/pages/clipboard_detail_drawer.dart';
import 'package:clipshare/features/history/providers/history_provider.dart';
import 'package:clipshare/features/history/widgets/history_content_editor.dart';
import 'package:clipshare/features/history/widgets/history_menu.dart';
import 'package:clipshare/features/home/providers/drawer_provider.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/models/history/module.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/base/multi_drawer.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/history_notifier_fakes.dart';

/// 大屏固定视口。
const _wideSize = Size(1000, 700);

/// 抽屉宽度，与应用的默认抽屉宽度一致。
const _drawerWidth = 400.0;

/// 打开抽屉的记录 id；写库用例把它落在内存库。
const _recordId = 7;

/// 等待 toast 自行消失的时长，长于其 4 秒的展示时间。
const _toastGone = Duration(seconds: 5);

/// toast 入场动画结束时长大致所需的时长。
const _toastShown = Duration(milliseconds: 400);

/// 抽屉退场动画播完后到从容器的栈中移除之间的延时，长于抽屉动画时长。
const _drawerRemovedDelay = Duration(milliseconds: 250);

/// 文本记录的操作菜单项文案，与卡片右键菜单一致，按展示顺序排列。
///
/// 全局 [l10n] 在用例开始时才赋值，因此写成取值时才求值的 getter。
List<String> get _textMenuLabels => [
  l10n.topUp,
  l10n.segmentWords,
  l10n.copyContent,
  l10n.customScripts,
  l10n.resyncRecord,
  l10n.tagsManagement,
  l10n.modifyContent,
  l10n.delete,
];

final _drawer = find.byType(ClipboardDetailDrawer);
final _menu = find.byType(CContextMenuPanel);
final _editor = find.byType(HistoryContentEditor);
final _dialog = find.byType(CDialogPanel);

/// 抽屉底栏的「更多」按钮。
final _moreButton = find.descendant(
  of: _drawer,
  matching: find.byWidgetPredicate(
    (widget) => widget is CIconButton && widget.tooltip == l10n.more,
  ),
);

/// 抽屉底栏的「修改内容」按钮。
final _editButton = find.descendant(
  of: _drawer,
  matching: find.byWidgetPredicate(
    (widget) => widget is CIconButton && widget.tooltip == l10n.modifyContent,
  ),
);

/// 抽屉底栏编辑态的「保存」按钮。
final _saveButton = find.descendant(
  of: _drawer,
  matching: find.widgetWithText(CButton, l10n.save),
);

/// 抽屉底栏编辑态的「取消」按钮。
final _cancelButton = find.descendant(
  of: _drawer,
  matching: find.widgetWithText(CButton, l10n.dialogCancelText),
);

/// 弹窗内的「确认」按钮。
final _dialogConfirm = find.descendant(
  of: _dialog,
  matching: find.widgetWithText(CButton, l10n.dialogConfirmText),
);

/// 编辑框内的可编辑文本。
final _input = find.descendant(
  of: _editor,
  matching: find.byType(EditableText),
);

/// 抽屉正文内的文案。
Finder _drawerText(String text) {
  return find.descendant(of: _drawer, matching: find.text(text));
}

/// 抽屉宿主：真实的 MultiDrawer 与它绑定的控制器，写库用例带内存库。
class _DrawerHost {
  _DrawerHost({required this.controller, required this.fakes, this.db});

  final MultiDrawerController controller;
  final _HostFakes fakes;
  final AppDatabase? db;
}

/// 宿主替身环境中可供断言的记录器。
class _HostFakes {
  _HostFakes({required this.histories, required this.syncPush});

  final FakeHistoriesNotifier histories;
  final FakeSyncPushNotifier syncPush;

  /// 写库用例下的历史记录器，保存经它转发增量事件。
  HistoryRecorderNotifier? recorder;
}

/// 在 MultiDrawer 宿主内打开 [history] 的详情抽屉；[withDatabase] 时把记录写入内存库。
Future<_DrawerHost> _openDrawer(
  WidgetTester tester, {
  required History history,
  required Future<History?> Function(
    HistoryCardMenuAction action,
    History history,
  ) onMenuSelected,
  HistoryMenuOptions menuOptions = const HistoryMenuOptions(),
  bool withDatabase = false,
}) async {
  final controller = MultiDrawerController();
  final fakes = _HostFakes(
    histories: FakeHistoriesNotifier(const []),
    syncPush: FakeSyncPushNotifier(),
  );
  AppDatabase? db;
  if (withDatabase) {
    db = AppDatabase(DatabaseConnection(NativeDatabase.memory()));
    addTearDown(db.close);
    await db.historyDao.add(history);
  }
  final container = ProviderContainer(
    overrides: [
      drawerProvider.overrideWith(() => FakeDrawerNotifier(controller)),
      deviceProvider.overrideWith(FakeDeviceNotifier.new),
      tagProvider.overrideWith(FakeTagNotifier.new),
      clipboardSourceProvider.overrideWith(FakeClipboardSourceNotifier.new),
      scriptsProvider.overrideWith(FakeScriptsNotifier.new),
      localDeviceInfoProvider.overrideWith(
        (ref) async => fakeLocalDeviceInfo(),
      ),
      historiesProvider.overrideWith(() => fakes.histories),
      syncPushProvider.overrideWith(() => fakes.syncPush),
      if (db != null) appDbProvider.overrideWith((ref) async => db!),
    ],
  );
  addTearDown(container.dispose);
  // 雪花 id 生成依赖本机信息就绪
  await container.read(deviceProvider.future);
  await container.read(tagProvider.future);
  await container.read(clipboardSourceProvider.future);
  await container.read(localDeviceInfoProvider.future);
  if (db != null) {
    // 数据库先于记录器就绪；记录器构建内同步读取数据库实例，未加载会卡住构建
    await container.read(appDbProvider.future);
    // 预热历史记录器，供保存用例订阅增量事件
    await container.read(historyRecorderProvider.future);
    fakes.recorder = container.read(historyRecorderProvider.notifier);
  }
  setViewSize(tester, _wideSize);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
        // 与应用一致：toast 宿主叠在导航器之上
        builder: (context, child) => Stack(
          children: [
            child!,
            // 大屏 toast 展示在顶部
            Align(
              alignment: Alignment.topCenter,
              child: CToastHost(controller: toastController),
            ),
          ],
        ),
        home: Scaffold(
          body: Stack(
            children: [
              const Positioned.fill(child: Text('history-list')),
              MultiDrawer(controller: controller, width: _drawerWidth),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  // 宿主先挂载再压入抽屉，与应用的打开顺序一致
  controller.push(
    ClipboardDetailDrawer(
      history: history,
      onMenuSelected: onMenuSelected,
      menuOptions: menuOptions,
    ),
    () => true,
  );
  await tester.pumpAndSettle();
  return _DrawerHost(controller: controller, fakes: fakes, db: db);
}

/// 点击「更多」并等待菜单入场。
Future<void> _openMoreMenu(WidgetTester tester) async {
  await tester.tap(_moreButton);
  await tester.pumpAndSettle();
}

/// 点选菜单项。
Future<void> _selectMenu(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

/// 等待 toast 入场。toast 带倒计时动画，用 pumpAndSettle 会把它的展示时间走完。
Future<void> _showToast(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(_toastShown);
}

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  /// 用例统一收尾：关闭仍存活的弹窗并等 toast 消失，避免污染后续用例。
  Future<void> runTest(
    WidgetTester tester,
    Future<void> Function() body,
  ) async {
    try {
      await body();
    } finally {
      await dialogManager.closeAll();
      await tester.pump(_toastGone);
      await tester.pumpAndSettle();
    }
  }

  group('详情抽屉「更多」', () {
    testWidgets('文本记录：「更多」排在修改内容按钮右侧，菜单项与卡片右键菜单一致', (tester) async {
      final host = await _openDrawer(
        tester,
        history: testHistory(id: _recordId),
        onMenuSelected: (_, _) async => null,
      );

      await runTest(tester, () async {
        final editRect = tester.getRect(_editButton);
        final moreRect = tester.getRect(_moreButton);
        expect(moreRect.left, greaterThanOrEqualTo(editRect.right));
        expect(
          moreRect.center.dy,
          moreOrLessEquals(editRect.center.dy, epsilon: 0.5),
        );

        await _openMoreMenu(tester);
        final labels = tester
            .widget<CContextMenuPanel>(_menu)
            .entries
            .map((entry) => entry.label);
        expect(labels, _textMenuLabels);
        expect(host.controller.length, 1);
      });
    });

    testWidgets('搜索态「更多」菜单展示定位入口并回调定位动作', (tester) async {
      final actions = <HistoryCardMenuAction>[];
      final host = await _openDrawer(
        tester,
        history: testHistory(id: _recordId),
        menuOptions: const HistoryMenuOptions(showLocate: true),
        onMenuSelected: (action, _) async {
          actions.add(action);
          return null;
        },
      );

      await runTest(tester, () async {
        await _openMoreMenu(tester);
        final labels = tester
            .widget<CContextMenuPanel>(_menu)
            .entries
            .map((entry) => entry.label)
            .toList();
        expect(labels.first, l10n.historyLocateAction);
        await _selectMenu(tester, l10n.historyLocateAction);

        expect(actions, [HistoryCardMenuAction.locate]);
        expect(host.controller.length, 1);
      });
    });

    testWidgets('定位态「更多」菜单展示返回搜索结果且不展示定位入口', (tester) async {
      final actions = <HistoryCardMenuAction>[];
      await _openDrawer(
        tester,
        history: testHistory(id: _recordId),
        menuOptions: const HistoryMenuOptions(showReturnToSearch: true),
        onMenuSelected: (action, _) async {
          actions.add(action);
          return null;
        },
      );

      await runTest(tester, () async {
        await _openMoreMenu(tester);
        final labels = tester
            .widget<CContextMenuPanel>(_menu)
            .entries
            .map((entry) => entry.label)
            .toList();
        expect(labels.first, l10n.historyReturnToSearch);
        expect(labels, isNot(contains(l10n.historyLocateAction)));
        await _selectMenu(tester, l10n.historyReturnToSearch);

        expect(actions, [HistoryCardMenuAction.returnToSearch]);
      });
    });

    testWidgets('点选修改内容：在抽屉内进入编辑态，不压入新抽屉也不回调列表', (tester) async {
      final actions = <HistoryCardMenuAction>[];
      final host = await _openDrawer(
        tester,
        history: testHistory(id: _recordId),
        onMenuSelected: (action, _) async {
          actions.add(action);
          return null;
        },
      );

      await runTest(tester, () async {
        await _openMoreMenu(tester);
        await _selectMenu(tester, l10n.modifyContent);

        expect(_editor, findsOneWidget);
        expect(
          tester.widget<HistoryContentEditor>(_editor).controller.text,
          'hello world',
        );
        expect(actions, isEmpty);
        expect(host.controller.length, 1);
      });
    });

    testWidgets('点选其余动作：原样回调列表，抽屉保持打开', (tester) async {
      final actions = <HistoryCardMenuAction>[];
      final host = await _openDrawer(
        tester,
        history: testHistory(id: _recordId),
        onMenuSelected: (action, history) async {
          actions.add(action);
          expect(history.id, _recordId);
          return null;
        },
      );

      await runTest(tester, () async {
        await _openMoreMenu(tester);
        await _selectMenu(tester, l10n.copyContent);

        expect(actions, [HistoryCardMenuAction.copy]);
        expect(host.controller.length, 1);
        expect(_drawer, findsOneWidget);
      });
    });

    testWidgets('点选置顶：回调列表，并用回传的记录刷新抽屉内容', (tester) async {
      final actions = <HistoryCardMenuAction>[];
      await _openDrawer(
        tester,
        history: testHistory(id: _recordId),
        onMenuSelected: (action, _) async {
          actions.add(action);
          if (action == HistoryCardMenuAction.top) {
            return testHistory(id: _recordId, content: 'pinned content', top: true);
          }
          return null;
        },
      );

      await runTest(tester, () async {
        await _openMoreMenu(tester);
        await _selectMenu(tester, l10n.topUp);

        expect(actions, [HistoryCardMenuAction.top]);
        expect(_drawerText('pinned content'), findsOneWidget);
      });
    });

    testWidgets('点选删除：先收起抽屉，再回调列表处理删除', (tester) async {
      final actions = <HistoryCardMenuAction>[];
      final host = await _openDrawer(
        tester,
        history: testHistory(id: _recordId),
        onMenuSelected: (action, _) async {
          actions.add(action);
          return null;
        },
      );

      await runTest(tester, () async {
        await _openMoreMenu(tester);
        await tester.tap(find.text(l10n.delete));
        await tester.pumpAndSettle();
        // 退场动画播完后抽屉不会立刻出栈，要等一段延时
        await tester.pump(_drawerRemovedDelay);
        await tester.pumpAndSettle();

        expect(actions, [HistoryCardMenuAction.delete]);
        expect(host.controller.length, 0);
        expect(_drawer, findsNothing);
      });
    });

    testWidgets('短信记录：不出修改内容按钮，菜单也不出修改内容与分词', (tester) async {
      await _openDrawer(
        tester,
        history: testHistory(id: _recordId, type: .sms),
        onMenuSelected: (_, _) async => null,
      );

      await runTest(tester, () async {
        expect(_editButton, findsNothing);
        expect(_moreButton, findsOneWidget);

        await _openMoreMenu(tester);
        final labels = tester
            .widget<CContextMenuPanel>(_menu)
            .entries
            .map((entry) => entry.label);
        expect(labels, isNot(contains(l10n.modifyContent)));
        expect(labels, isNot(contains(l10n.segmentWords)));
      });
    });
  });

  group('详情抽屉编辑保存', () {
    testWidgets('保存需二次确认，确认后写库、提示成功并回到展示态', (tester) async {
      final host = await _openDrawer(
        tester,
        history: testHistory(id: _recordId),
        withDatabase: true,
        onMenuSelected: (_, _) async => null,
      );

      await runTest(tester, () async {
        // 保存经记录器转发增量，提前订阅更新事件
        final eventFuture = host.fakes.recorder!.events.firstWhere((event) => event.isUpdate);
        await tester.tap(_editButton);
        await tester.pumpAndSettle();
        await tester.enterText(_input, 'changed');
        await tester.pump();
        await tester.tap(_saveButton);
        await tester.pumpAndSettle();
        expect(find.text(l10n.confirmModifyContent), findsOneWidget);

        await tester.tap(_dialogConfirm);
        await _showToast(tester);

        expect(find.text(l10n.updateSuccess), findsOneWidget);
        expect(_editor, findsNothing);
        expect(_drawerText('changed'), findsOneWidget);
        final db = host.db!;
        final stored = await db.historyDao.getById(_recordId);
        expect(stored!.content, 'changed');
        expect(stored.size, 'changed'.length);
        // 增量事件经记录器异步转发，用真实异步等待其到达
        final delta = await tester.runAsync(() => eventFuture.timeout(const Duration(seconds: 5)));
        expect(delta, isNotNull);
        expect(delta!.history.content, 'changed');
        expect(host.fakes.syncPush.pushed.single.module, Module.history);
      });
    });

    testWidgets('取消编辑：还原内容并回到展示态', (tester) async {
      await _openDrawer(
        tester,
        history: testHistory(id: _recordId),
        onMenuSelected: (_, _) async => null,
      );

      await runTest(tester, () async {
        await tester.tap(_editButton);
        await tester.pumpAndSettle();
        await tester.enterText(_input, 'changed');
        await tester.pump();
        await tester.tap(_cancelButton);
        await tester.pumpAndSettle();

        expect(_editor, findsNothing);
        expect(_drawerText('hello world'), findsOneWidget);
      });
    });
  });
}
