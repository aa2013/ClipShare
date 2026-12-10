import 'package:clipshare/core/services/clipboard/android_environment_status_provider.dart';
import 'package:clipshare/features/settings/utils/android_environment_resume_refresh.dart';
import 'package:clipshare_clipboard_listener/enums.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 记录复查次数，避免触达真实平台检查。
class _FakeEnvStatusNotifier extends AndroidEnvironmentStatusNotifier {
  int refreshCalls = 0;

  @override
  Future<AndroidEnvironmentStatus> build() async {
    return const AndroidEnvironmentStatus(
      workingMode: EnvironmentType.none,
      health: .ignored,
    );
  }

  @override
  Future<void> refresh() async {
    refreshCalls++;
  }
}

/// 使用 mixin 的最小壳层，用于验证生命周期回调。
class _Probe extends ConsumerStatefulWidget {
  const _Probe();

  @override
  ConsumerState<_Probe> createState() => _ProbeState();
}

class _ProbeState extends ConsumerState<_Probe>
    with WidgetsBindingObserver, AndroidEnvironmentResumeRefresh<_Probe> {
  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}

void main() {
  testWidgets('回到前台复查 Android 工作环境，其余生命周期与销毁后不复查', (tester) async {
    final envStatus = _FakeEnvStatusNotifier();
    await tester.pumpWidget(ProviderScope(
      overrides: [androidEnvironmentStatusProvider.overrideWith(() => envStatus)],
      child: const _Probe(),
    ));
    expect(envStatus.refreshCalls, 0);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(envStatus.refreshCalls, 0);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(envStatus.refreshCalls, 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(envStatus.refreshCalls, 2);

    // 壳层销毁后观察者应已移除。
    await tester.pumpWidget(const SizedBox());
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(envStatus.refreshCalls, 2);
  });
}
