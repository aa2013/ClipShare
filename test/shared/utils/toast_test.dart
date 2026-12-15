import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('toast 入口按类型与时长写入控制器', (tester) async {
    final controller = CToastController();
    final manager = ToastManager(controller);
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) {
              context = ctx;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    manager.success(context, 'ok');
    manager.warn(context, 'warn');
    manager.error(context, 'err');
    manager.info(context, 'info');

    expect(
      controller.items.map((item) => item.type),
      [CToastType.ok, CToastType.warn, CToastType.err, CToastType.info],
    );
    expect(controller.items.every((item) => item.seconds == 4), isTrue);
  });

  testWidgets('toast 优先使用当前窗口的 ToastScope 控制器', (tester) async {
    final fallback = CToastController();
    final window = CToastController();
    addTearDown(fallback.dispose);
    addTearDown(window.dispose);
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: ToastScope(
          controller: window,
          child: Builder(
            builder: (ctx) {
              context = ctx;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    ToastManager(fallback).success(context, 'scoped');

    expect(window.items, hasLength(1));
    expect(fallback.items, isEmpty);
  });
}
