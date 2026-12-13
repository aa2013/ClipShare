import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/settings/float/float_window_settings_provider.dart';
import 'package:clipshare/features/settings/enums/settings_search_key.dart';
import 'package:clipshare/features/settings/pages/level2/settings_float_window_page.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/enums/config_key.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:drift/native.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase database;
  late ProviderContainer container;

  setUp(() async {
    l10n = AppLocalizationsEn();
    database = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => database),
      ],
    );
    await container.read(appDbProvider.future);
    await database.configDao.addOrUpdate(ConfigKey.showHistoryFloat, 'true');
    await database.configDao.addOrUpdate(ConfigKey.historyFloatHandleWidth, '32');
  });

  tearDown(() async {
    container.dispose();
    await database.close();
  });

  /// 读取滑杆行右侧的宽度数值。
  String widthLabel(WidgetTester tester) {
    final text = tester.widget<Text>(
      find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            widget.textAlign == TextAlign.right &&
            widget.data != null,
      ),
    );
    return text.data!;
  }

  /// 挂载悬浮窗设置里的把手宽度滑杆行。
  Future<void> pumpWidthRow(WidgetTester tester) {
    return tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, child) {
                final entries = const SettingsFloatWindowPage().buildSettingEntries(
                  context,
                  ref,
                );
                final card = entries.whereType<SettingCard>().firstWhere(
                  (entry) => entry.searchKeys.contains(
                    SettingsSearchKey.commonSettingsShowHistoriesFloatWindow,
                  ),
                );
                return card.description!;
              },
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('拖动只更新本地预览，松手后才写库', (tester) async {
    await tester.runAsync(
      () => container.read(floatWindowSettingsProvider.future),
    );
    await pumpWidthRow(tester);
    expect(widthLabel(tester), '32');

    final slider = find.byType(CSlider);
    final rect = tester.getRect(slider);
    // 从当前值 32 对应的圆点位置起手，避免按下跳值干扰断言。
    final travel = rect.width - 16;
    final startX = rect.left + 8 + travel * (32 - 5) / 45;
    final gesture = await tester.startGesture(
      Offset(startX, rect.center.dy),
      kind: PointerDeviceKind.touch,
    );
    await tester.pump();
    await gesture.moveBy(const Offset(150, 0));
    await tester.pump();

    final preview = widthLabel(tester);
    expect(preview, isNot('32'));
    final savedBeforeRelease = await tester.runAsync(
      () => database.configDao.getConfigByKey(
        ConfigKey.historyFloatHandleWidth,
        0,
      ),
    );
    expect(savedBeforeRelease, 32);

    await gesture.up();
    await tester.pump();
    // 提交链含平台震动与数据库写入，需要真实异步推进。
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();

    final savedAfterRelease = await tester.runAsync(
      () => database.configDao.getConfigByKey(
        ConfigKey.historyFloatHandleWidth,
        0,
      ),
    );
    expect(savedAfterRelease, int.parse(preview));
    expect(widthLabel(tester), preview);

    await tester.pump(const Duration(milliseconds: 200));
  });
}
