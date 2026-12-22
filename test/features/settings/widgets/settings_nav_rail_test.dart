import 'dart:async';

import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/widgets/nav/settings_nav_rail.dart';
import 'package:clipshare/features/settings/widgets/search/settings_search_field.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/widgets/app_version_label.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  testWidgets('设置导航栏渲染导航项并回调选中分区', (tester) async {
    final controller = TextEditingController();
    SettingsSection? picked;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        // 版本号依赖设备信息平台查询，用未完成的 Future 保持加载态，避免触达插件通道。
        localDeviceInfoProvider.overrideWith((ref) => Completer<LocalDeviceInfo>().future),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 600,
            child: SettingsNavRail(
              sections: const [.general, .appearancePreference, .hotKey],
              selected: .general,
              onSelect: (section) => picked = section,
              searchController: controller,
            ),
          ),
        ),
      ),
    ));
    expect(find.byType(SettingsSearchField), findsOneWidget);
    expect(find.text(SettingsSection.general.title), findsOneWidget);
    expect(find.text(SettingsSection.appearancePreference.title), findsOneWidget);
    await tester.tap(find.text(SettingsSection.appearancePreference.title));
    expect(picked, SettingsSection.appearancePreference);
  });

  testWidgets('设置导航栏不展示版本号', (tester) async {
    final controller = TextEditingController();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        localDeviceInfoProvider.overrideWith((ref) => Completer<LocalDeviceInfo>().future),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 600,
            child: SettingsNavRail(
              sections: const [.general, .appearancePreference],
              selected: .general,
              onSelect: (section) {},
              searchController: controller,
            ),
          ),
        ),
      ),
    ));
    expect(find.byType(AppVersionLabel), findsNothing);
  });

  testWidgets('导航项超出高度时导航区滚动，不产生溢出', (tester) async {
    final controller = TextEditingController();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        localDeviceInfoProvider.overrideWith((ref) => Completer<LocalDeviceInfo>().future),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 240,
            child: SettingsNavRail(
              sections: List.of(SettingsSection.values),
              selected: .general,
              onSelect: (section) {},
              searchController: controller,
            ),
          ),
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
    expect(find.byType(ListView), findsOneWidget);
    // 底部项未进入视口时依赖滚动，滚到最后一项应可见。
    await tester.dragUntilVisible(
      find.text(SettingsSection.aboutLog.title),
      find.byType(ListView),
      const Offset(0, -40),
    );
    expect(find.text(SettingsSection.aboutLog.title), findsOneWidget);
  });
}
