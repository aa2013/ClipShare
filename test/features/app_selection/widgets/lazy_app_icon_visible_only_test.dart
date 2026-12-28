import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/features/app_selection/widgets/lazy_app_icon.dart';
import 'package:clipshare/shared/constants/assets.dart';
import 'package:clipshare/shared/widgets/loading/loading.dart';
import 'package:clipshare/shared/widgets/memory_image_with_not_found.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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

  /// 完成某个应用的图标加载。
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

final _iconB64 = base64Encode(emptyPngBytes);

AppInfo _app(int index) {
  return AppInfo(
    id: 0,
    appId: 'pkg$index',
    devId: 'self',
    name: 'Pkg $index',
    iconB64: '',
  );
}

void main() {
  testWidgets('来源列表只给视口内可见行请求图标', (tester) async {
    const total = 300;
    final apps = [for (var i = 0; i < total; i++) _app(i)];
    final notifier = _RecordingNotifier(apps);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [clipboardSourceProvider.overrideWith(() => notifier)],
        child: MaterialApp(
          theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
          home: Scaffold(
            body: SizedBox(
              height: 400,
              child: ListView(
                children: [
                  for (final app in apps)
                    ListTile(
                      title: Text(app.name),
                      leading: LazyAppIcon(app: app, size: 24),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    // 首帧布局完成后再推一帧，让可见性判定生效
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    // 只有视口内的少量行发起了请求，远少于全部 300 个
    expect(notifier.requests.length, lessThan(30));
    expect(notifier.requests, contains('pkg0'));
    // 靠近末尾的行不可见，不应被请求
    expect(notifier.requests, isNot(contains('pkg${total - 1}')));
  });

  testWidgets('滚动到列表末尾后，末尾行才请求图标', (tester) async {
    const total = 300;
    final apps = [for (var i = 0; i < total; i++) _app(i)];
    final notifier = _RecordingNotifier(apps);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [clipboardSourceProvider.overrideWith(() => notifier)],
        child: MaterialApp(
          theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
          home: Scaffold(
            body: SizedBox(
              height: 400,
              child: ListView.builder(
                itemCount: total,
                itemBuilder: (context, index) {
                  final app = apps[index];
                  return ListTile(
                    title: Text(app.name),
                    leading: LazyAppIcon(app: app, size: 24),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(notifier.requests, isNot(contains('pkg${total - 1}')));

    // 逐段拖到列表末尾
    for (var i = 0; i < 60; i++) {
      await tester.drag(find.byType(Scrollable), const Offset(0, -600));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 50));

    expect(notifier.requests, contains('pkg${total - 1}'));
  });

  testWidgets('图标加载完成后原地刷新，不需要重开列表', (tester) async {
    final app = _app(0);
    final notifier = _RecordingNotifier([app]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [clipboardSourceProvider.overrideWith(() => notifier)],
        child: MaterialApp(
          theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
          home: Scaffold(
            body: SizedBox(
              height: 400,
              child: ListView(
                children: [
                  ListTile(
                    title: Text(app.name),
                    leading: LazyAppIcon(app: app, size: 24),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(notifier.requests, ['pkg0']);
    expect(find.byType(Loading), findsOneWidget);

    notifier.completeIcon('pkg0');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(Loading), findsNothing);
    expect(find.byType(MemImageWithNotFound), findsOneWidget);
  });
}
