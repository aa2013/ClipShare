import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/features/app_selection/source_picker_entry.dart';
import 'package:clipshare/features/app_selection/widgets/lazy_app_icon.dart';
import 'package:clipshare/shared/constants/assets.dart';
import 'package:clipshare/shared/widgets/loading/loading.dart';
import 'package:clipshare/shared/widgets/memory_image_with_not_found.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _iconB64 = base64Encode(emptyPngBytes);

final _selfDev = emptyDevice(guid: 'self', devName: 'Self');

/// 记录图标请求；请求可挂起，由测试决定何时完成。
class _RecordingNotifier extends ClipboardSourceNotifier {
  _RecordingNotifier(this.apps);

  final List<AppInfo> apps;
  final requests = <String>[];
  final pending = <String, Completer<Uint8List?>>{};

  @override
  Future<ClipboardSourceState> build() async {
    return ClipboardSourceState(
      appInfos: const {},
      installedApps: {for (final app in apps) app.appId: app},
    );
  }

  @override
  Future<Uint8List?> ensureAppIcon(String appId) {
    requests.add(appId);
    return pending.putIfAbsent(appId, Completer<Uint8List?>.new).future;
  }

  /// 完成某个应用的图标加载并回写来源状态。
  void completeIcon(String appId) {
    final current = state.value!;
    final installed = {for (final item in current.installedApps) item.appId: item};
    installed[appId] = installed[appId]!.copyWith(iconB64: _iconB64);
    state = AsyncData(ClipboardSourceState(
      appInfos: {for (final item in current.appInfos) item.appId: item},
      installedApps: installed,
    ));
    pending[appId]?.complete(emptyPngBytes);
  }
}

AppInfo _app(int index) {
  return AppInfo(
    id: 0,
    appId: 'pkg$index',
    devId: _selfDev.guid,
    name: 'Pkg $index',
    iconB64: '',
  );
}

Future<void> _openPicker(WidgetTester tester, _RecordingNotifier notifier, List<AppInfo> apps) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [clipboardSourceProvider.overrideWith(() => notifier)],
      child: MaterialApp(
        theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showSourcePicker(
                  context,
                  sources: apps,
                  devices: [_selfDev],
                  iconBuilder: (app) => LazyAppIcon(app: app, size: 24),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  // 加载指示器是无限旋转动画，只能定长推进帧
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('来源弹窗分组列出大量应用时，只请求视口内的图标', (tester) async {
    const total = 300;
    final apps = [for (var i = 0; i < total; i++) _app(i)];
    final notifier = _RecordingNotifier(apps);

    await _openPicker(tester, notifier, apps);

    // 弹窗内几百行全部挂载，但只有可见的一小部分发起图标请求
    expect(notifier.requests.length, lessThan(30));
    expect(notifier.requests, contains('pkg0'));
    expect(notifier.requests, isNot(contains('pkg${total - 1}')));
  });

  testWidgets('来源弹窗内可见行图标加载完成后原地刷新', (tester) async {
    final apps = [_app(0), _app(1)];
    final notifier = _RecordingNotifier(apps);

    await _openPicker(tester, notifier, apps);

    expect(notifier.requests, contains('pkg0'));
    expect(find.byType(Loading), findsWidgets);

    notifier.completeIcon('pkg0');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // 已加载的行换成图标，无需重开弹窗
    expect(find.byType(MemImageWithNotFound), findsOneWidget);
  });
}
