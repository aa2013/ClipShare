import 'package:clipshare/core/extensions/context_extension.dart';
import 'package:clipshare/theme/app/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('immersiveSystemUiOverlayStyle', () {
    test('浅色主题且导航栏可被覆盖：系统栏全透明、图标深色、关闭对比度遮罩', () {
      final style = immersiveSystemUiOverlayStyle(Brightness.light, coverNavigationBar: true);

      expect(style.statusBarColor, Colors.transparent);
      expect(style.systemNavigationBarColor, Colors.transparent);
      expect(style.statusBarIconBrightness, Brightness.dark);
      expect(style.statusBarBrightness, Brightness.light);
      expect(style.systemNavigationBarIconBrightness, Brightness.dark);
      expect(style.systemStatusBarContrastEnforced, isFalse);
      expect(style.systemNavigationBarContrastEnforced, isFalse);
    });

    test('深色主题且导航栏可被覆盖：系统栏全透明、图标浅色', () {
      final style = immersiveSystemUiOverlayStyle(Brightness.dark, coverNavigationBar: true);

      expect(style.statusBarColor, Colors.transparent);
      expect(style.systemNavigationBarColor, Colors.transparent);
      expect(style.statusBarIconBrightness, Brightness.light);
      expect(style.statusBarBrightness, Brightness.dark);
      expect(style.systemNavigationBarIconBrightness, Brightness.light);
    });

    test('导航栏无法被覆盖时沿用主题底色，状态栏保持透明', () {
      final light = immersiveSystemUiOverlayStyle(Brightness.light, coverNavigationBar: false);
      final dark = immersiveSystemUiOverlayStyle(Brightness.dark, coverNavigationBar: false);

      expect(light.systemNavigationBarColor, lightThemeData.colorScheme.surface);
      expect(dark.systemNavigationBarColor, darkThemeData.colorScheme.surfaceBright);
      expect(light.statusBarColor, Colors.transparent);
      expect(dark.statusBarColor, Colors.transparent);
    });
  });

  group('applySystemUIOverlayStyle', () {
    testWidgets('通过平台通道下发透明沉浸的系统栏配置', (tester) async {
      final calls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        calls.add(call);
        return null;
      });
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null);
      });

      // 测试宿主非 Android，导航栏按可被覆盖处理。
      await applySystemUIOverlayStyle(Brightness.dark);
      // 样式经零延时定时器后才下发，需要推进一小段时间。
      await tester.pump(const Duration(milliseconds: 1));

      final call = calls.lastWhere((call) => call.method == 'SystemChrome.setSystemUIOverlayStyle');
      final args = call.arguments as Map<String, dynamic>;
      expect(args['statusBarColor'], 0);
      expect(args['systemNavigationBarColor'], 0);
      expect(args['statusBarIconBrightness'], 'Brightness.light');
      expect(args['systemNavigationBarIconBrightness'], 'Brightness.light');
      expect(args['systemStatusBarContrastEnforced'], isFalse);
      expect(args['systemNavigationBarContrastEnforced'], isFalse);
    });
  });
}
