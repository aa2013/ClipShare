import 'dart:ui' show ImageFilter;

import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/widgets/layouts/dialog_frame_layout.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 测试宿主：为弹窗 API 提供合法 context。
class _DialogHost extends StatefulWidget {
  const _DialogHost();

  @override
  State<_DialogHost> createState() => _DialogHostState();
}

class _DialogHostState extends State<_DialogHost> {
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('dialog-host')),
    );
  }
}

void main() {
  /// 渲染宿主并返回其 state，供各用例获得可用 BuildContext。
  Future<_DialogHostState> pumpHost(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: _DialogHost()),
    );
    return tester.state<_DialogHostState>(find.byType(_DialogHost));
  }

  /// 用例结束清理：关闭所有存活弹窗并等待动画结束，避免
  /// static 注册表与同内容去重集合污染下一个用例。
  Future<void> closeRemaining(WidgetTester tester) async {
    await dialogManager.closeAll();
    await tester.pumpAndSettle();
  }

  /// 依次弹出三个内容不同的提示弹窗（避开同内容去重），返回对应控制器。
  Future<List<DialogController?>> openThreeTips(
    WidgetTester tester,
    BuildContext context,
  ) async {
    final first = await dialogManager.tips(context, text: 'AAA');
    final second = await dialogManager.tips(context, text: 'BBB');
    final third = await dialogManager.tips(context, text: 'CCC');
    await tester.pumpAndSettle();
    return [first, second, third];
  }

  group('DialogManager 多弹窗与关闭', () {
    testWidgets('三个提示弹窗可同时叠放显示', (tester) async {
      final state = await pumpHost(tester);
      final dialogs = await openThreeTips(tester, state.context);

      expect(dialogs, hasLength(3));
      expect(dialogs.whereType<DialogController>(), hasLength(3));
      expect(find.text('AAA'), findsOneWidget);
      expect(find.text('BBB'), findsOneWidget);
      expect(find.text('CCC'), findsOneWidget);

      await closeRemaining(tester);
    });

    testWidgets('关闭中间弹窗：仅中间消失，上下弹窗保留', (tester) async {
      final state = await pumpHost(tester);
      final dialogs = await openThreeTips(tester, state.context);

      final middle = dialogs[1]!;
      final closed = await middle.close();
      await tester.pumpAndSettle();

      expect(closed, isTrue);
      expect(middle.closed, isTrue);
      expect(find.text('BBB'), findsNothing);
      expect(find.text('AAA'), findsOneWidget);
      expect(find.text('CCC'), findsOneWidget);

      await closeRemaining(tester);
    });

    testWidgets('closeAllInWindow(animated: false) 无退场动画地移除本窗口弹窗', (tester) async {
      final state = await pumpHost(tester);
      final dialogs = await openThreeTips(tester, state.context);
      expect(dialogs.whereType<DialogController>(), hasLength(3));

      await dialogManager.closeAllInWindow(null, animated: false);
      // 无退场动画：一次 pump 后弹窗即消失。
      await tester.pump();

      expect(find.text('AAA'), findsNothing);
      expect(find.text('BBB'), findsNothing);
      expect(find.text('CCC'), findsNothing);

      await closeRemaining(tester);
    });

    testWidgets('重复关闭已关闭弹窗是幂等的', (tester) async {
      final state = await pumpHost(tester);
      final dialogs = await openThreeTips(tester, state.context);

      final middle = dialogs[1]!;
      await middle.close();
      await tester.pumpAndSettle();

      final secondClose = await middle.close();
      await tester.pumpAndSettle();

      expect(secondClose, isTrue);
      expect(find.text('AAA'), findsOneWidget);
      expect(find.text('CCC'), findsOneWidget);

      await closeRemaining(tester);
    });

    testWidgets('关闭栈顶弹窗走 pop 路径：仅栈顶消失', (tester) async {
      final state = await pumpHost(tester);
      final dialogs = await openThreeTips(tester, state.context);

      final top = dialogs[2]!;
      final closed = await top.close();
      await tester.pumpAndSettle();

      expect(closed, isTrue);
      expect(find.text('CCC'), findsNothing);
      expect(find.text('AAA'), findsOneWidget);
      expect(find.text('BBB'), findsOneWidget);

      await closeRemaining(tester);
    });

    testWidgets('closeById 可关闭中间弹窗', (tester) async {
      final state = await pumpHost(tester);
      final dialogs = await openThreeTips(tester, state.context);

      final middle = dialogs[1]!;
      final closed = await dialogManager.closeById(middle.id);
      await tester.pumpAndSettle();

      expect(closed, isTrue);
      expect(find.text('BBB'), findsNothing);
      expect(find.text('AAA'), findsOneWidget);
      expect(find.text('CCC'), findsOneWidget);

      await closeRemaining(tester);
    });

    testWidgets('closeById 对已关闭 id 返回 false', (tester) async {
      final state = await pumpHost(tester);
      final dialogs = await openThreeTips(tester, state.context);

      final top = dialogs[2]!;
      await top.close();
      await tester.pumpAndSettle();

      final closed = await dialogManager.closeById(top.id);
      expect(closed, isFalse);

      await closeRemaining(tester);
    });

    testWidgets('closeAll 一次关闭全部弹窗并清空注册表', (tester) async {
      final state = await pumpHost(tester);
      final dialogs = await openThreeTips(tester, state.context);

      await dialogManager.closeAll();
      await tester.pumpAndSettle();

      expect(find.text('AAA'), findsNothing);
      expect(find.text('BBB'), findsNothing);
      expect(find.text('CCC'), findsNothing);
      expect(dialogs.every((dialog) => dialog!.closed), isTrue);

      await closeRemaining(tester);
    });

    testWidgets('关闭中间弹窗后注册表不残留该弹窗', (tester) async {
      final state = await pumpHost(tester);
      final dialogs = await openThreeTips(tester, state.context);

      final middle = dialogs[1]!;
      await middle.close();
      await tester.pumpAndSettle();

      final reopened = await dialogManager.closeById(middle.id);
      expect(reopened, isFalse);

      await closeRemaining(tester);
    });
  });

  group('tips 按钮行为', () {
    testWidgets('默认仅显示一个确定按钮，点击后自动关闭', (tester) async {
      final state = await pumpHost(tester);
      await dialogManager.tips(state.context, text: 'hello');
      await tester.pumpAndSettle();

      // 兜底文案来自英文翻译，不依赖运行时语言绑定。
      expect(find.text('Confirm'), findsOneWidget);
      expect(find.text('Cancel'), findsNothing);

      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(find.text('hello'), findsNothing);

      await closeRemaining(tester);
    });

    testWidgets('配置 cancel 与 neutral 槽位后按钮全部显示', (tester) async {
      final state = await pumpHost(tester);
      await dialogManager.tips(
        state.context,
        text: 'confirm message',
        actions: const DialogActions(
          confirm: DialogAction(text: 'CONFIRM'),
          cancel: DialogAction(text: 'CANCEL'),
          neutral: DialogAction(text: 'NEUTRAL'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('CONFIRM'), findsOneWidget);
      expect(find.text('CANCEL'), findsOneWidget);
      expect(find.text('NEUTRAL'), findsOneWidget);

      await closeRemaining(tester);
    });

    testWidgets('确认按钮回调可被触发', (tester) async {
      final state = await pumpHost(tester);
      var confirmed = false;
      await dialogManager.tips(
        state.context,
        text: 'callback message',
        actions: DialogActions(
          confirm: DialogAction(
            text: 'GO',
            onPressed: () {
              confirmed = true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('GO'));
      await tester.pumpAndSettle();

      expect(confirmed, isTrue);
      expect(find.text('callback message'), findsNothing);

      await closeRemaining(tester);
    });

    testWidgets('autoDismiss=false 时点击按钮不会自动关闭', (tester) async {
      final state = await pumpHost(tester);
      await dialogManager.tips(
        state.context,
        text: 'keep open',
        autoDismiss: false,
        actions: const DialogActions(
          confirm: DialogAction(text: 'CONFIRM'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('CONFIRM'));
      await tester.pumpAndSettle();

      expect(find.text('keep open'), findsOneWidget);

      await closeRemaining(tester);
    });

    testWidgets('不传按钮槽位时弹窗无按钮', (tester) async {
      final state = await pumpHost(tester);
      await dialogManager.tips(
        state.context,
        text: 'no actions',
        actions: const DialogActions(
          confirm: null,
          cancel: null,
          neutral: null,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('no actions'), findsOneWidget);
      expect(find.byType(CButton), findsNothing);

      await closeRemaining(tester);
    });
  });

  group('样式对齐原型', () {
    testWidgets('tips 使用不透明渐变面板与 300ms 过渡', (tester) async {
      final state = await pumpHost(tester);
      await dialogManager.tips(state.context, text: 'styled');
      await tester.pumpAndSettle();

      final panelFinder = find.byType(CDialogPanel);
      expect(panelFinder, findsOneWidget);
      expect(tester.widget<CDialogPanel>(panelFinder).maxWidth, 480);
      expect(
        find.descendant(
          of: panelFinder,
          matching: find.byType(BackdropFilter),
        ),
        findsNothing,
      );
      final panelSurface = find.descendant(
        of: panelFinder,
        matching: find.byType(CGlassSurface),
      );
      final panelGradient =
          tester.widget<CGlassSurface>(panelSurface).gradient! as LinearGradient;
      expect(panelGradient.colors.first, isNot(panelGradient.colors.last));
      for (final color in panelGradient.colors) {
        expect(color.toARGB32() >> 24, 0xFF);
      }

      final route = ModalRoute.of(tester.element(panelFinder))!;
      expect(route.transitionDuration, const Duration(milliseconds: 300));

      await closeRemaining(tester);
    });

    testWidgets('默认遮罩为主题 10% 黑', (tester) async {
      final state = await pumpHost(tester);
      await dialogManager.tips(state.context, text: 'barrier');
      await tester.pumpAndSettle();

      // 遮罩色由过渡内的共用遮罩绘制，路由自带遮罩保持透明
      final barrier = tester.widget<ModalBarrier>(
        find.byType(ModalBarrier).last,
      );
      expect(barrier.color, isNull);
      final scrim = tester.widget<CScrimBackdrop>(find.byType(CScrimBackdrop));
      expect(scrim.tint, const Color(0x1A000000));
      expect(scrim.progress, 1);

      await closeRemaining(tester);
    });

    testWidgets('遮罩模糊强度取 scrimSigma 并随过渡进度插值', (tester) async {
      final state = await pumpHost(tester);
      await dialogManager.tips(state.context, text: 'blur progress');
      // 进场进行到一半：模糊强度处于 0 与满值之间
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final entering = tester.widget<CScrimBackdrop>(find.byType(CScrimBackdrop));
      expect(entering.progress, inExclusiveRange(0, 1));
      expect(entering.sigma, CMaterialConfig.standard.scrimSigma);
      final enteringBlur = tester.widget<BackdropFilter>(find.byType(BackdropFilter)).filter;
      final fullBlur = ImageFilter.blur(sigmaX: entering.sigma, sigmaY: entering.sigma);
      expect(enteringBlur, isNot(fullBlur));
      expect(enteringBlur, isNot(ImageFilter.blur(sigmaX: 0, sigmaY: 0)));

      await tester.pumpAndSettle();
      expect(tester.widget<CScrimBackdrop>(find.byType(CScrimBackdrop)).progress, 1);
      expect(tester.widget<BackdropFilter>(find.byType(BackdropFilter)).filter, fullBlur);

      await closeRemaining(tester);
    });

    testWidgets('存在背景快照边界时点击空白遮罩仍可关闭提示弹窗', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => CBackdropSnapshotBoundary(
            child: child ?? const SizedBox.shrink(),
          ),
          home: const _DialogHost(),
        ),
      );
      final state = tester.state<_DialogHostState>(find.byType(_DialogHost));
      await dialogManager.tips(state.context, text: 'snapshot barrier');
      await tester.pumpAndSettle();
      expect(find.byType(CBackdropSnapshot), findsOneWidget);

      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      expect(find.text('snapshot barrier'), findsNothing);

      await closeRemaining(tester);
    });

    testWidgets('全局关闭模糊时弹窗仍保持模糊与 10% 遮罩', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [CMaterialConfig.degraded]),
          home: const _DialogHost(),
        ),
      );
      final state = tester.state<_DialogHostState>(find.byType(_DialogHost));
      await dialogManager.tips(state.context, text: 'degraded');
      await tester.pumpAndSettle();

      final scrim = tester.widget<CScrimBackdrop>(find.byType(CScrimBackdrop));
      expect(scrim.tint, const Color(0x1A000000));
      expect(scrim.sigma, CMaterialConfig.degraded.scrimSigma);
      expect(find.byType(BackdropFilter), findsOneWidget);

      await closeRemaining(tester);
    });

    testWidgets('scrim 关闭的内嵌选择弹窗不叠加第二层遮罩，空白处点击仍走 onClose', (tester) async {
      final state = await pumpHost(tester);
      late final DialogController dialog;
      dialog = dialogManager.open(
        state.context,
        CPickerDialog(
          open: true,
          title: 'Picker',
          options: const [CPickerOption(key: 'a', label: 'A')],
          scrim: false,
          onCommit: (keys) async => true,
          onClose: () => dialog.close(),
        ),
      );
      await tester.pumpAndSettle();

      // 只有路由过渡绘制的一层遮罩
      expect(find.byType(CScrimBackdrop), findsOneWidget);
      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(find.descendant(of: find.byType(CPickerDialog), matching: find.byType(CScrimBackdrop)), findsNothing);

      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      expect(dialog.closed, isTrue);
      expect(find.text('Picker'), findsNothing);

      await closeRemaining(tester);
    });

    testWidgets('全局关闭模糊时弹窗内嵌浮层仍保持模糊', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [CMaterialConfig.degraded]),
          home: const _DialogHost(),
        ),
      );
      final state = tester.state<_DialogHostState>(find.byType(_DialogHost));
      // CDialog 的遮罩与模糊由 COverlay 从主题材质配置解析。
      dialogManager.open(
        state.context,
        const CDialog(
          open: true,
          title: 'Picker',
          body: Text('picker-body'),
          actions: [],
        ),
        barrierColor: Colors.transparent,
      );
      await tester.pumpAndSettle();

      expect(find.text('picker-body'), findsOneWidget);
      // 路由级模糊 + COverlay 浮层模糊。
      expect(find.descendant(
        of: find.byType(CDialog),
        matching: find.byType(BackdropFilter),
      ), findsOneWidget);
      await closeRemaining(tester);
    });

    testWidgets('按钮使用 CButton 并支持动态禁用', (tester) async {
      final state = await pumpHost(tester);
      final enabled = ValueNotifier<bool>(false);
      addTearDown(enabled.dispose);
      await dialogManager.tips(
        state.context,
        text: 'button',
        actions: DialogActions(
          confirm: DialogAction(text: 'DISABLED', enabled: enabled),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CButton), findsOneWidget);
      expect(tester.widget<CButton>(find.byType(CButton)).onPressed, isNull);

      enabled.value = true;
      await tester.pump();
      expect(tester.widget<CButton>(find.byType(CButton)).onPressed, isNotNull);

      await closeRemaining(tester);
    });

    testWidgets('loading 使用不透明渐变面板且取消按钮可关闭', (tester) async {
      final state = await pumpHost(tester);
      var cancelled = false;
      dialogManager.loading(
        state.context,
        showCancel: true,
        onCancel: () => cancelled = true,
      );
      // Loading 内的进度圈持续动画，不能等待 settle。
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(CDialogPanel), findsOneWidget);
      await tester.tap(find.byType(CButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(cancelled, isTrue);
      expect(find.byType(CDialogPanel), findsNothing);

      await closeRemaining(tester);
    });

    testWidgets('frame 使用不透明渐变面板并保持尺寸区间', (tester) async {
      final state = await pumpHost(tester);
      dialogManager.frame(
        state.context,
        title: 'Frame',
        content: const Text('frame-body'),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DialogFrameLayout), findsOneWidget);
      final surface = find.byType(CGlassSurface);
      expect(surface, findsOneWidget);
      expect(
        find.descendant(of: surface, matching: find.byType(BackdropFilter)),
        findsNothing,
      );
      final gradientColors =
          (tester.widget<CGlassSurface>(surface).gradient! as LinearGradient)
              .colors;
      expect(gradientColors.first, isNot(gradientColors.last));
      for (final color in gradientColors) {
        expect(color.toARGB32() >> 24, 0xFF);
      }
      final size = tester.getSize(surface);
      expect(size.width, 480);
      expect(size.height, 420);

      await closeRemaining(tester);
    });
  });
}
