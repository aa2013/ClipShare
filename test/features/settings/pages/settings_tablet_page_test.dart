import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/settings/app_update/app_update_settings_provider.dart';
import 'package:clipshare/core/settings/material/material_effects_settings_provider.dart';
import 'package:clipshare/core/settings/preference/appearance_settings_provider.dart';
import 'package:clipshare/core/settings/preference/preference_settings_provider.dart';
import 'package:clipshare/features/licenses/constants/licenses.dart';
import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/pages/settings_tablet.dart';
import 'package:clipshare/features/settings/widgets/nav/settings_nav_rail.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/app/version.dart';
import 'package:clipshare/shared/widgets/base/sub_page_header.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:drift/native.dart';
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
  late AppDatabase database;
  late ProviderContainer container;

  setUp(() async {
    l10n = AppLocalizationsEn();
    database = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => database),
        appLocalizationsProvider.overrideWithValue(AppLocalizationsEn()),
        localDeviceInfoProvider.overrideWith((ref) async => _fakeLocalDeviceInfo()),
        appLaunchAtStartupProvider.overrideWith((ref) async => false),
      ],
    );
    await container.read(appDbProvider.future);
    await container.read(localDeviceInfoProvider.future);
    // 默认分区 build 内 requireValue 读取配置，先等加载完成再渲染。
    await container.read(preferenceSettingsProvider.future);
    await container.read(appThemeProvider.future);
    await container.read(languageProvider.future);
    await container.read(startMiniProvider.future);
    await container.read(appLaunchAtStartupProvider.future);
    await container.read(materialEffectsSettingsProvider.future);
    await container.read(appUpdateSettingsProvider.future);
  });

  tearDown(() async {
    container.dispose();
    await database.close();
  });

  /// 渲染宽屏设置弹窗壳层（左导航 + 右内容），模拟弹窗尺寸。
  Future<void> pumpSettings(WidgetTester tester) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 720,
              height: 520,
              child: SettingsTabletPage(),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  /// 导航栏可滚动，先滚到目标分区再点击。
  Future<void> selectSection(WidgetTester tester, SettingsSection section) async {
    final navList = find.descendant(of: find.byType(SettingsNavRail), matching: find.byType(ListView));
    final target = find.descendant(of: navList, matching: find.text(section.title));
    await tester.dragUntilVisible(
      target,
      navList,
      const Offset(0, -60),
    );
    // ListView 预构建的视口外条目不算可见，确保滚入视口后再点击。
    await tester.ensureVisible(target);
    await tester.pump();
    await tester.tap(target);
    await tester.pump();
  }

  testWidgets('关于页点击开源许可在弹窗右侧打开二级页并可返回', (tester) async {
    await pumpSettings(tester);

    await selectSection(tester, .aboutLog);
    expect(find.text('Open Source Licenses'), findsOneWidget);

    await tester.tap(find.text('Open Source Licenses'));
    await tester.pump();
    // 二级页替换右侧内容，左侧导航仍在
    expect(find.byType(SubPageHeader), findsOneWidget);
    // 左侧导航仍在，右侧为许可证列表
    expect(find.descendant(of: find.byType(SubPageHeader), matching: find.text('About')), findsOneWidget);
    expect(find.text(licenseInfos.first.name), findsOneWidget);

    // 点击二级页头返回按钮回到关于分区
    await tester.tap(find.descendant(of: find.byType(SubPageHeader), matching: find.byType(CIconButton)));
    await tester.pump();
    expect(find.byType(SubPageHeader), findsNothing);
    expect(find.text('Open Source Licenses'), findsOneWidget);
  });

  testWidgets('关于页点击帮助在弹窗右侧打开帮助二级页并可返回', (tester) async {
    await pumpSettings(tester);

    await selectSection(tester, .aboutLog);
    await tester.tap(find.text('Help'));
    await tester.pump();
    expect(find.byType(SubPageHeader), findsOneWidget);
    expect(find.descendant(of: find.byType(SubPageHeader), matching: find.text('Help')), findsOneWidget);
    expect(find.text('Guide'), findsOneWidget);
    expect(find.text('FAQ'), findsOneWidget);
    expect(find.text('Changelog'), findsOneWidget);

    // 点击二级页头返回按钮回到关于分区
    await tester.tap(find.descendant(of: find.byType(SubPageHeader), matching: find.byType(CIconButton)));
    await tester.pump();
    expect(find.byType(SubPageHeader), findsNothing);
    expect(find.text('Help'), findsOneWidget);
  });

  testWidgets('关于页点击入口箭头也能打开二级页', (tester) async {
    await pumpSettings(tester);

    await selectSection(tester, .aboutLog);
    final arrows = find.byIcon(Icons.chevron_right_rounded);
    expect(arrows, findsNWidgets(2));
    // 第二个箭头属于「帮助」入口。
    await tester.tap(arrows.last);
    await tester.pump();
    expect(find.byType(SubPageHeader), findsOneWidget);
    expect(find.descendant(of: find.byType(SubPageHeader), matching: find.text('Help')), findsOneWidget);
  });

  testWidgets('二级页内按返回键先回上一级而非关闭弹窗', (tester) async {
    await pumpSettings(tester);

    await selectSection(tester, .aboutLog);
    await tester.tap(find.text('Open Source Licenses'));
    await tester.pump();
    expect(find.byType(SubPageHeader), findsOneWidget);

    // 模拟系统返回键
    final dynamic widgetsAppState = tester.state(find.byType(WidgetsApp));
    await widgetsAppState.didPopRoute();
    await tester.pump();
    expect(find.byType(SubPageHeader), findsNothing);
    expect(find.text('Open Source Licenses'), findsOneWidget);
  });
}
