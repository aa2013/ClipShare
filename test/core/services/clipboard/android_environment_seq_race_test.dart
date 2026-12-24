import 'package:clipshare/core/services/clipboard/android_environment_status_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare_clipboard_listener/enums.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// 构建真实环境状态 notifier 的容器。
  ///
  /// 桌面测试机上 build 返回 ignored，检查链路通过公共的
  /// checkWithSeqGuard 驱动，检查所需的工作模式配置经 override 注入。
  ProviderContainer buildContainer() {
    final container = ProviderContainer(
      overrides: [
        clipboardSettingsProvider.overrideWith(
          (ref) async => const ClipboardSettings(workingMode: EnvironmentType.shizuku),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  testWidgets('标记不可用写入 warning 状态', (tester) async {
    final container = buildContainer();
    final notifier = container.read(androidEnvironmentStatusProvider.notifier);
    await container.read(androidEnvironmentStatusProvider.future);

    notifier.markShizukuUnavailable();
    expect(container.read(androidEnvironmentStatusProvider).value?.health, AndroidEnvironmentHealth.warning);
  });

  testWidgets('并发检查时过期结论作废并保留已写入的最新状态', (tester) async {
    final container = buildContainer();
    final notifier = container.read(androidEnvironmentStatusProvider.notifier);
    await container.read(androidEnvironmentStatusProvider.future);

    // 标记不可用写入 warning，随后发起的检查若序号过期不得覆盖该状态
    notifier.markShizukuUnavailable();
    final staleCheck = notifier.checkWithSeqGuard(EnvironmentType.none);
    final freshCheck = notifier.checkWithSeqGuard(EnvironmentType.androidPre10);

    // 过期检查保留 provider 已写入的 warning，而非自身的 ignored 结论
    expect((await staleCheck).health, AndroidEnvironmentHealth.warning);
    // 新一轮检查序号未过期，采纳自身结论
    expect((await freshCheck).health, AndroidEnvironmentHealth.normal);
  });
}
