import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/services/clipboard/android_environment_status_provider.dart';
import 'package:clipshare/core/services/clipboard/clipboard_service_provider.dart';
import 'package:clipshare/core/services/permission/permission_info.dart';
import 'package:clipshare/core/services/permission/permission_info_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/gen/app_localizations_zh.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare_clipboard_listener/clipboard_manager.dart';
import 'package:clipshare_clipboard_listener/enums.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 跳过真实平台初始化并复用 Shizuku 回调逻辑的剪贴板服务替身。
class _TestClipboardNotifier extends ClipboardNotifier {
  @override
  Future<void> build() async {}
}

/// 记录权限同步调用次数，避免触达真实权限检查。
class _FakePermissionInfoNotifier extends PermissionInfoNotifier {
  var accessibilitySyncCalls = 0;

  @override
  Future<PermissionInfo> build() async => const PermissionInfo();

  @override
  Future<bool> syncAccessibilityPermission({bool showDialog = false}) async {
    accessibilitySyncCalls++;
    return true;
  }
}

/// 记录环境状态标记与刷新调用。
class _RecordingEnvStatusNotifier extends AndroidEnvironmentStatusNotifier {
  var unavailableMarks = 0;
  var refreshCalls = 0;

  @override
  Future<AndroidEnvironmentStatus> build() async {
    return const AndroidEnvironmentStatus(
      workingMode: EnvironmentType.shizuku,
      health: .normal,
    );
  }

  @override
  void markShizukuUnavailable() {
    unavailableMarks++;
  }

  @override
  Future<void> refresh() async {
    refreshCalls++;
  }
}

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  test('非 Shizuku 工作模式不生成不可用状态', () {
    final shizuku = resolveShizukuUnavailableStatus(EnvironmentType.shizuku);
    expect(shizuku, isNotNull);
    expect(shizuku!.health, AndroidEnvironmentHealth.warning);
    expect(shizuku.shizukuVersion, isNull);
    expect(resolveShizukuUnavailableStatus(EnvironmentType.root), isNull);
    expect(resolveShizukuUnavailableStatus(EnvironmentType.none), isNull);
    expect(resolveShizukuUnavailableStatus(EnvironmentType.androidPre10), isNull);
  });

  testWidgets('binder 断开标记不可用；恢复请求失败时弹出提示，断开后不再重复弹窗', (tester) async {
    // 授权引导弹窗固定 480 宽，测试字体下英文双按钮文案超宽溢出，改用中文文案渲染
    l10n = AppLocalizationsZh();

    final messages = <MethodCall>[];
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel(kChannelName),
      (call) async {
        messages.add(call);
        return true;
      },
    );
    addTearDown(() => messenger.setMockMethodCallHandler(const MethodChannel(kChannelName), null));

    final envStatus = _RecordingEnvStatusNotifier();
    final permissionInfo = _FakePermissionInfoNotifier();
    final clipboard = _TestClipboardNotifier();
    final container = ProviderContainer(
      overrides: [
        clipboardSettingsProvider.overrideWith((ref) async => const ClipboardSettings(workingMode: EnvironmentType.shizuku)),
        androidEnvironmentStatusProvider.overrideWith(() => envStatus),
        permissionInfoProvider.overrideWith(() => permissionInfo),
        clipboardProvider.overrideWith(() => clipboard),
      ],
    );
    addTearDown(container.dispose);
    await container.read(clipboardSettingsProvider.future);
    await container.read(androidEnvironmentStatusProvider.future);
    await container.read(clipboardProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(navigatorKey: navigatorKey, home: const Scaffold()),
      ),
    );

    // binder 断开：只标记不可用，不刷新也不触发权限请求
    await clipboard.handleShizukuBinderStatusChanged(false);
    expect(envStatus.unavailableMarks, 1);
    expect(envStatus.refreshCalls, 0);
    expect(messages, isEmpty);

    // binder 可用后检查权限（非 Android 返回未授权）并发起请求，等待授权回调
    await clipboard.handleShizukuBinderStatusChanged(true);
    expect(messages, isEmpty);

    // 请求失败回调：标记不可用并弹出提示
    await clipboard.onPermissionStatusChanged(EnvironmentType.shizuku, false);
    await tester.pumpAndSettle();
    expect(envStatus.unavailableMarks, 2);
    expect(find.text(l10n.shizukuRequestFailedDialogText), findsOneWidget);
    await tester.tap(find.text(l10n.dialogConfirmText));
    await tester.pumpAndSettle();

    // 断开会重置请求状态，随后的未授权回调不再弹窗
    await clipboard.handleShizukuBinderStatusChanged(true);
    await clipboard.handleShizukuBinderStatusChanged(false);
    await clipboard.onPermissionStatusChanged(EnvironmentType.shizuku, false);
    await tester.pumpAndSettle();
    expect(envStatus.unavailableMarks, 4);
    expect(find.text(l10n.shizukuRequestFailedDialogText), findsNothing);
  });

  testWidgets('Shizuku 授权 granted 后启动监听并刷新环境状态', (tester) async {
    final messages = <MethodCall>[];
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel(kChannelName),
      (call) async {
        messages.add(call);
        return true;
      },
    );
    addTearDown(() => messenger.setMockMethodCallHandler(const MethodChannel(kChannelName), null));

    final envStatus = _RecordingEnvStatusNotifier();
    final permissionInfo = _FakePermissionInfoNotifier();
    final clipboard = _TestClipboardNotifier();
    final container = ProviderContainer(
      overrides: [
        clipboardSettingsProvider.overrideWith((ref) async => const ClipboardSettings(workingMode: EnvironmentType.shizuku)),
        androidEnvironmentStatusProvider.overrideWith(() => envStatus),
        permissionInfoProvider.overrideWith(() => permissionInfo),
        clipboardProvider.overrideWith(() => clipboard),
      ],
    );
    addTearDown(container.dispose);
    await container.read(clipboardSettingsProvider.future);
    await container.read(androidEnvironmentStatusProvider.future);
    await container.read(clipboardProvider.future);

    await clipboard.onPermissionStatusChanged(EnvironmentType.shizuku, true);
    await tester.pump();

    expect(
      messages.any((call) => call.method == kStartListening && (call.arguments as Map)['env'] == EnvironmentType.shizuku.name),
      isTrue,
    );
    expect(permissionInfo.accessibilitySyncCalls, 1);
    expect(envStatus.refreshCalls, 1);
  });
}
