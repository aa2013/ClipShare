import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages, implementation_imports
import 'package:irondash_message_channel/irondash_message_channel.dart';
// ignore: depend_on_referenced_packages, implementation_imports
import 'package:super_native_extensions/src/native/context.dart' as sne;

/// 模拟原生拖拽与菜单通道，避免测试进程在挂载拖拽组件时因缺少原生实现抛异常。
void mockNativeDragChannels() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(
    const MethodChannel('dev.irondash.engine_context'),
    (call) async {
      if (call.method == 'getEngineHandle') {
        return 1;
      }
      return null;
    },
  );
  final context = sne.superNativeExtensionsContext;
  if (context is MockMessageChannelContext) {
    context.registerMockMethodCallHandler('DragManager', (call) async => null);
    context.registerMockMethodCallHandler('MenuManager', (call) async => null);
  }
}
