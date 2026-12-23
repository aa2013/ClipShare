import 'dart:convert';
import 'dart:typed_data';

import 'package:clipshare/core/database/tables/app_info.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/features/app_selection/widgets/lazy_app_icon.dart';
import 'package:clipshare/shared/constants/assets.dart';
import 'package:clipshare/shared/widgets/memory_image_with_not_found.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _iconB64 = base64Encode(emptyPngBytes);

AppInfo _installedApp(String appId, {String iconB64 = ''}) {
  return AppInfo(
    id: 0,
    appId: appId,
    devId: 'self',
    name: appId,
    iconB64: iconB64,
  );
}

/// 记录按需图标请求，并允许测试主动回写已安装应用图标状态。
class _FakeClipboardSourceNotifier extends ClipboardSourceNotifier {
  _FakeClipboardSourceNotifier(this.initialState);

  final ClipboardSourceState initialState;
  final requested = <String>[];

  @override
  Future<ClipboardSourceState> build() async {
    return initialState;
  }

  @override
  Future<Uint8List?> ensureAppIcon(String appId) async {
    requested.add(appId);
    return null;
  }

  /// 模拟图标加载完成后的来源状态刷新。
  void setInstalledIcon(String appId, String iconB64) {
    final current = state.value;
    if (current == null) {
      return;
    }
    final installed = {for (final app in current.installedApps) app.appId: app};
    final app = installed[appId];
    if (app == null) {
      return;
    }
    installed[appId] = app.copyWith(iconB64: iconB64);
    state = AsyncData(ClipboardSourceState(
      appInfos: {for (final item in current.appInfos) item.appId: item},
      installedApps: installed,
    ));
  }
}

Widget _wrap(_FakeClipboardSourceNotifier notifier, Widget child) {
  return ProviderScope(
    overrides: [clipboardSourceProvider.overrideWith(() => notifier)],
    child: MaterialApp(
      theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
      home: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  testWidgets('已有图标时不发起按需加载请求', (tester) async {
    final app = _installedApp('pkg', iconB64: _iconB64);
    final notifier = _FakeClipboardSourceNotifier(
      ClipboardSourceState(
        appInfos: const {},
        installedApps: {'pkg': app},
      ),
    );

    await tester.pumpWidget(_wrap(notifier, LazyAppIcon(app: app, size: 24)));
    await tester.pump();

    expect(notifier.requested, isEmpty);
    expect(find.byType(MemImageWithNotFound), findsOneWidget);
  });

  testWidgets('缺少图标时请求一次并在状态更新后展示图标', (tester) async {
    final app = _installedApp('pkg');
    final notifier = _FakeClipboardSourceNotifier(
      ClipboardSourceState(
        appInfos: const {},
        installedApps: {'pkg': app},
      ),
    );

    await tester.pumpWidget(_wrap(notifier, LazyAppIcon(app: app, size: 24)));
    await tester.pump();

    expect(notifier.requested, ['pkg']);
    expect(find.byType(MemImageWithNotFound), findsNothing);

    await tester.pump();
    expect(notifier.requested, ['pkg']);

    notifier.setInstalledIcon('pkg', _iconB64);
    await tester.pump();

    expect(notifier.requested, ['pkg']);
    expect(find.byType(MemImageWithNotFound), findsOneWidget);
  });

  testWidgets('切换应用后按新 appId 重新请求图标', (tester) async {
    final appA = _installedApp('pkgA');
    final appB = _installedApp('pkgB');
    final notifier = _FakeClipboardSourceNotifier(
      ClipboardSourceState(
        appInfos: const {},
        installedApps: {'pkgA': appA, 'pkgB': appB},
      ),
    );

    await tester.pumpWidget(_wrap(notifier, LazyAppIcon(app: appA, size: 24)));
    await tester.pump();
    expect(notifier.requested, ['pkgA']);

    await tester.pumpWidget(_wrap(notifier, LazyAppIcon(app: appB, size: 24)));
    await tester.pump();
    expect(notifier.requested, ['pkgA', 'pkgB']);
  });
}