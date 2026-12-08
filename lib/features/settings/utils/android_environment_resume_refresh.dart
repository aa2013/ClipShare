import 'dart:async';

import 'package:clipshare/core/services/clipboard/android_environment_status_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 设置页壳层回到前台时复查 Android 工作环境，避免从系统授权页返回后状态滞后。
///
/// 挂在常驻的设置页壳层而不是通用内容上：宽屏只有选中「通用」时才挂载内容，
/// 但工作环境状态应在整个设置页打开期间保持最新。
mixin AndroidEnvironmentResumeRefresh<T extends ConsumerStatefulWidget> on ConsumerState<T>, WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      return;
    }
    final androidEnvStatus = ref.read(androidEnvironmentStatusProvider.notifier);
    unawaited(androidEnvStatus.refresh());
  }
}
