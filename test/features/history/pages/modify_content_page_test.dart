import 'dart:async';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/features/history/pages/modify_content_page.dart';
import 'package:clipshare/features/history/providers/history_modify_provider.dart';
import 'package:clipshare/features/history/widgets/history_content_editor.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/routing/app_routes.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/app_bar_back_button.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/history_notifier_fakes.dart';

/// 小屏固定视口，与原型的小屏容器同尺寸。
const _compactSize = Size(384, 679);

/// 进入页面时带入的原文。
const _originContent = 'origin';

/// 上一页（列表）的占位文案，用来确认已经退回。
const _listMarker = 'history-list';

/// 等待 toast 自行消失的时长，长于其 4 秒的展示时间。
const _toastGone = Duration(seconds: 5);

/// toast 入场动画结束时长大致所需的时长。
const _toastShown = Duration(milliseconds: 400);

final _page = find.byType(ModifyContentPage);
final _backButton = find.byType(AppBarBackButton);
final _dialog = find.byType(CDialogPanel);

/// 编辑框内的可编辑文本。
final _editor = find.descendant(
  of: find.byType(HistoryContentEditor),
  matching: find.byType(EditableText),
);

/// 页面底部的「保存」按钮。
final _saveButton = find.descendant(
  of: _page,
  matching: find.widgetWithText(CButton, l10n.save),
);

/// 页面底部的「取消」按钮。
final _cancelButton = find.descendant(
  of: _page,
  matching: find.widgetWithText(CButton, l10n.dialogCancelText),
);

/// 弹窗内的「确认」按钮。
final _dialogConfirm = find.descendant(
  of: _dialog,
  matching: find.widgetWithText(CButton, l10n.dialogConfirmText),
);

/// 弹窗内的「取消」按钮。
final _dialogCancel = find.descendant(
  of: _dialog,
  matching: find.widgetWithText(CButton, l10n.dialogCancelText),
);

/// 记录保存调用并返回预设结果的修改服务替身。
class _FakeModifyNotifier extends HistoryModifyNotifier {
  final calls = <({History history, String content})>[];

  History? result = testHistory(id: 1, content: 'updated');

  @override
  Future<History?> modifyContent(History history, String content) async {
    calls.add((history: history, content: content));
    return result;
  }
}

/// 渲染列表占位页后压入修改内容页，返回可断言的替身。
Future<_FakeModifyNotifier> _pumpPage(WidgetTester tester) async {
  final notifier = _FakeModifyNotifier();
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const Scaffold(body: Text(_listMarker)),
      ),
      GoRoute(
        path: AppRoutes.modifyContent.path,
        name: AppRoutes.modifyContent.name,
        builder: (context, state) {
          final args = state.extra as ModifyContentRouteArgs;
          return ModifyContentPage(history: args.history);
        },
      ),
    ],
  );
  addTearDown(router.dispose);
  final container = ProviderContainer(
    overrides: [
      historyModifyProvider.overrideWith(() => notifier),
    ],
  );
  addTearDown(container.dispose);
  setViewSize(tester, _compactSize);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
        routerConfig: router,
        // 与应用一致：toast 宿主叠在导航器之上
        builder: (context, child) => Stack(
          children: [
            child!,
            // 小屏 toast 展示在底部
            Align(
              alignment: Alignment.bottomCenter,
              child: CToastHost(controller: toastController),
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  unawaited(
    router.pushNamed(
      AppRoutes.modifyContent.name,
      extra: ModifyContentRouteArgs(
        history: testHistory(content: _originContent),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return notifier;
}

/// 修改编辑框内容。
Future<void> _edit(WidgetTester tester, String text) async {
  await tester.enterText(_editor, text);
  await tester.pump();
}

/// 等待 toast 入场。toast 带倒计时动画，用 pumpAndSettle 会把它的展示时间走完。
Future<void> _showToast(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(_toastShown);
}

/// 是否已退回列表页。
bool _backToList(WidgetTester tester) {
  return _page.evaluate().isEmpty && find.text(_listMarker).evaluate().isNotEmpty;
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

  group('修改内容页', () {
    testWidgets('带入原文，未改动时保存不可用', (tester) async {
      await _pumpPage(tester);

      await runTest(tester, () async {
        expect(
          tester
              .widget<HistoryContentEditor>(find.byType(HistoryContentEditor))
              .controller
              .text,
          _originContent,
        );
        expect(tester.widget<CButton>(_saveButton).onPressed, isNull);
      });
    });

    testWidgets('改动后保存可用，改回原文后保存不可用', (tester) async {
      await _pumpPage(tester);

      await runTest(tester, () async {
        await _edit(tester, 'changed');
        expect(tester.widget<CButton>(_saveButton).onPressed, isNotNull);

        await _edit(tester, _originContent);
        expect(tester.widget<CButton>(_saveButton).onPressed, isNull);
      });
    });

    testWidgets('保存前二次确认：确认后写入新内容、提示成功并返回上一页', (tester) async {
      final notifier = await _pumpPage(tester);

      await runTest(tester, () async {
        await _edit(tester, 'changed');
        await tester.tap(_saveButton);
        await tester.pumpAndSettle();
        expect(find.text(l10n.confirmModifyContent), findsOneWidget);
        expect(notifier.calls, isEmpty);

        await tester.tap(_dialogConfirm);
        await _showToast(tester);

        expect(notifier.calls.single.content, 'changed');
        expect(notifier.calls.single.history.content, _originContent);
        expect(find.text(l10n.updateSuccess), findsOneWidget);
        // 返回上一页的转场播完后回到列表
        await tester.pumpAndSettle();
        expect(_backToList(tester), isTrue);
      });
    });

    testWidgets('写入失败：提示失败并留在页面', (tester) async {
      final notifier = await _pumpPage(tester);
      notifier.result = null;

      await runTest(tester, () async {
        await _edit(tester, 'changed');
        await tester.tap(_saveButton);
        await tester.pumpAndSettle();
        await tester.tap(_dialogConfirm);
        await _showToast(tester);

        expect(find.text(l10n.updateFailed), findsOneWidget);
        expect(_page, findsOneWidget);
        expect(notifier.calls, hasLength(1));
      });
    });

    testWidgets('保存确认框点取消：不写入并留在页面', (tester) async {
      final notifier = await _pumpPage(tester);

      await runTest(tester, () async {
        await _edit(tester, 'changed');
        await tester.tap(_saveButton);
        await tester.pumpAndSettle();
        await tester.tap(_dialogCancel);
        await tester.pumpAndSettle();

        expect(_dialog, findsNothing);
        expect(notifier.calls, isEmpty);
        expect(_page, findsOneWidget);
      });
    });

    testWidgets('未改动时点取消直接返回', (tester) async {
      await _pumpPage(tester);

      await runTest(tester, () async {
        await tester.tap(_cancelButton);
        await tester.pumpAndSettle();

        expect(_dialog, findsNothing);
        expect(_backToList(tester), isTrue);
      });
    });

    testWidgets('有改动时点取消需确认：取消留在页面，确认后丢弃改动返回', (tester) async {
      await _pumpPage(tester);

      await runTest(tester, () async {
        await _edit(tester, 'changed');
        await tester.tap(_cancelButton);
        await tester.pumpAndSettle();
        expect(find.text(l10n.unsavedTips), findsOneWidget);

        await tester.tap(_dialogCancel);
        await tester.pumpAndSettle();
        expect(_dialog, findsNothing);
        expect(_page, findsOneWidget);

        await tester.tap(_cancelButton);
        await tester.pumpAndSettle();
        await tester.tap(_dialogConfirm);
        await tester.pumpAndSettle();
        expect(_backToList(tester), isTrue);
      });
    });

    testWidgets('顶栏返回键：未改动直接返回，有改动先确认', (tester) async {
      await _pumpPage(tester);

      await runTest(tester, () async {
        await _edit(tester, 'changed');
        await tester.tap(_backButton);
        await tester.pumpAndSettle();
        expect(find.text(l10n.unsavedTips), findsOneWidget);
        expect(_page, findsOneWidget);

        await tester.tap(_dialogCancel);
        await tester.pumpAndSettle();
        await _edit(tester, _originContent);
        await tester.tap(_backButton);
        await tester.pumpAndSettle();

        expect(_dialog, findsNothing);
        expect(_backToList(tester), isTrue);
      });
    });
  });
}
