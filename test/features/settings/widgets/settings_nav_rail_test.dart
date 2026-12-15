import 'dart:async';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/widgets/nav/settings_nav_rail.dart';
import 'package:clipshare/features/settings/widgets/search/settings_search_field.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/app/version.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 构造仅用于版本展示的本机信息，避免触达平台设备查询。
LocalDeviceInfo _fakeLocalDeviceInfo() {
  return LocalDeviceInfo(
    baseDeviceInfo: BaseDeviceInfo(
      guid: 'guid',
      name: 'dev',
      type: PlatformType.windows,
    ),
    appVersion: const AppVersion('1.5.5', '32'),
    androidOsVersion: 0,
    localName: 'dev',
    self: const Device(
      guid: 'guid',
      devName: 'dev',
      uid: 0,
      type: 'windows',
      isPaired: true,
    ),
  );
}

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
              sections: const [.general, .preference, .hotKey],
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
    expect(find.text(SettingsSection.preference.title), findsOneWidget);
    await tester.tap(find.text(SettingsSection.preference.title));
    expect(picked, SettingsSection.preference);
  });

  testWidgets('版本号贴底展示且带 Beta 徽标', (tester) async {
    final controller = TextEditingController();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        localDeviceInfoProvider.overrideWith((ref) async => _fakeLocalDeviceInfo()),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 600,
            child: SettingsNavRail(
              sections: const [.general, .preference],
              selected: .general,
              onSelect: (section) {},
              searchController: controller,
            ),
          ),
        ),
      ),
    ));
    await tester.pump();
    expect(find.text('v1.5.5'), findsOneWidget);
    expect(find.text('Beta'), findsOneWidget);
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
