import 'package:clipshare/core/constants/network_constants.dart';
import 'package:clipshare/core/services/transport/socket/forward/forward_server_provider.dart';
import 'package:clipshare/features/device/widgets/add_device_dialog.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 固定中转服务器为已连接，切换中转模式时不弹未连接提示。
class _FakeForwardServerNotifier extends ForwardServerNotifier {
  /// 跳过真实 build 注册的断连清理，避免测试销毁容器时访问其他 provider。
  @override
  bool build() => true;

  @override
  bool get connected => true;
}

void main() {
  Future<void> pumpDialog(WidgetTester tester) async {
    final container = ProviderContainer(
      overrides: [forwardServerProvider.overrideWith(_FakeForwardServerNotifier.new)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
          home: const Scaffold(body: AddDeviceDialog()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('默认展示 IP/端口字段与取消/连接按钮', (tester) async {
    await pumpDialog(tester);

    expect(find.text(l10n.addDeviceDialogTitle), findsOneWidget);
    expect(find.text('IP'), findsOneWidget);
    expect(find.text(l10n.port), findsOneWidget);
    // 端口默认填入服务器端口。
    expect(find.text(port.toString()), findsOneWidget);
    expect(find.text(l10n.forwardMode), findsOneWidget);
    expect(find.text(l10n.dialogCancelText), findsOneWidget);
    expect(find.text(l10n.connect), findsOneWidget);
    // 面板固定收窄到 380，避免 IP 输入框过长。
    expect(tester.getSize(find.byType(CGlassSurface)).width, 380);
  });

  testWidgets('输入无效时点击连接在正文展示字段错误', (tester) async {
    await pumpDialog(tester);

    await tester.enterText(find.byType(CTextField).first, 'abc');
    await tester.tap(find.text(l10n.connect));
    await tester.pumpAndSettle();
    expect(find.text(l10n.errorFormatIp), findsOneWidget);
    expect(find.text(l10n.connectFailed), findsNothing);

    // 清空端口后再次连接，IP 与端口错误同时展示。
    await tester.enterText(find.byType(CTextField).last, '');
    await tester.tap(find.text(l10n.connect));
    await tester.pumpAndSettle();
    expect(find.text(l10n.errorFormatIp), findsOneWidget);
    expect(find.text('1-65535'), findsOneWidget);
  });

  testWidgets('端口输入只保留数字', (tester) async {
    await pumpDialog(tester);

    await tester.enterText(find.byType(CTextField).last, 'ab12cd');
    expect(find.text('12'), findsOneWidget);
  });

  testWidgets('开启中转模式后切换为设备 ID 输入并校验必填', (tester) async {
    await pumpDialog(tester);

    await tester.tap(find.byType(CSwitch));
    await tester.pumpAndSettle();
    expect(find.text(l10n.deviceId), findsOneWidget);
    expect(find.text('IP'), findsNothing);

    await tester.tap(find.text(l10n.connect));
    await tester.pumpAndSettle();
    expect(find.text(l10n.pleaseInput), findsOneWidget);
  });
}
