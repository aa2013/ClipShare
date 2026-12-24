import 'dart:convert';
import 'dart:typed_data';

import 'package:clipshare/core/database/tables/app_info.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/features/history/widgets/app_icon.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/constants/assets.dart';
import 'package:clipshare/shared/widgets/loading/loading.dart';
import 'package:clipshare/shared/widgets/memory_image_with_not_found.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _iconB64 = base64Encode(emptyPngBytes);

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

Widget _wrap(_FakeClipboardSourceNotifier notifier) {
  return ProviderScope(
    overrides: [clipboardSourceProvider.overrideWith(() => notifier)],
    child: MaterialApp(
      theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
      home: const Scaffold(body: Center(child: AppIcon(appId: 'pkg'))),
    ),
  );
}

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  testWidgets('本地来源缺少图标时请求图标并在加载后刷新展示', (tester) async {
    const app = AppInfo(
      id: 0,
      appId: 'pkg',
      devId: 'self',
      name: 'Local App',
      iconB64: '',
    );
    final notifier = _FakeClipboardSourceNotifier(
      const ClipboardSourceState(
        appInfos: {},
        installedApps: {'pkg': app},
      ),
    );

    await tester.pumpWidget(_wrap(notifier));
    await tester.pump();
    expect(notifier.requested, ['pkg']);
    // 加载在途时展示 loading 占位
    expect(find.byType(Loading), findsOneWidget);

    await tester.pump();
    // 假实现未产出字节：确认加载失败后回退占位图标
    final initialImage = tester.widget<MemImageWithNotFound>(find.byType(MemImageWithNotFound));
    expect(initialImage.key, const Key(''));

    await tester.pump();
    expect(notifier.requested, ['pkg']);

    notifier.setInstalledIcon('pkg', _iconB64);
    await tester.pump();

    expect(notifier.requested, ['pkg']);
    final loadedImage = tester.widget<MemImageWithNotFound>(find.byType(MemImageWithNotFound));
    expect(loadedImage.key, Key(_iconB64));
  });
}