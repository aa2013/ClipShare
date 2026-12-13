import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/runtime/app_state/app_state.dart';
import 'package:clipshare/core/runtime/app_state/app_state_provider.dart';
import 'package:clipshare/core/services/permission/permission_info.dart';
import 'package:clipshare/core/services/permission/permission_info_provider.dart';
import 'package:clipshare/core/services/rules/models/rule_state.dart';
import 'package:clipshare/core/services/rules/rules_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/core/settings/material/material_effects_settings_provider.dart';
import 'package:clipshare/core/settings/notification/notification_settings.dart';
import 'package:clipshare/core/settings/notification/notification_settings_provider.dart';
import 'package:clipshare/core/settings/quick/quick_settings.dart';
import 'package:clipshare/core/settings/quick/quick_settings_provider.dart';
import 'package:clipshare/core/settings/sync/sync_settings.dart';
import 'package:clipshare/core/settings/sync/sync_settings_provider.dart';
import 'package:clipshare/features/settings/widgets/general/settings_general_content.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare/shared/enums/config_key.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 隔离网络监听，只提供初始化状态。
class _AppStateNotifier extends AppStateNotifier {
  @override
  AppState build() => const AppState();
}

/// 隔离平台权限通道，返回全部未授权的初始快照。
class _PermissionNotifier extends PermissionInfoNotifier {
  @override
  Future<PermissionInfo> build() async => const PermissionInfo();
}

/// 隔离规则执行器，避免测试触达 Lua 运行时与数据库。
class _RulesNotifier extends RulesExecutorNotifier {
  @override
  Future<RuleState> build() async => const RuleState(rules: [], scriptModules: []);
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
        appStateProvider.overrideWith(_AppStateNotifier.new),
        permissionInfoProvider.overrideWith(_PermissionNotifier.new),
        rulesExecutorProvider.overrideWith(_RulesNotifier.new),
        quickSettingsProvider.overrideWith((ref) => const QuickSettings()),
        clipboardSettingsProvider.overrideWith((ref) => const ClipboardSettings()),
        notificationSettingsProvider.overrideWith((ref) => const NotificationSettings()),
        syncSettingsProvider.overrideWith((ref) => const SyncSettings()),
      ],
    );
    await container.read(appDbProvider.future);
  });

  tearDown(() async {
    container.dispose();
    await database.close();
  });

  /// 读取指定设置行右侧的开关。
  CSwitch switchByTitle(WidgetTester tester, String title) {
    final row = find.ancestor(
      of: find.text(title),
      matching: find.byType(CListRow),
    );
    return tester.widget<CSwitch>(
      find.descendant(of: row, matching: find.byType(CSwitch)),
    );
  }

  testWidgets('渐变与毛玻璃开关默认开启，切换后写库并刷新配置', (tester) async {
    await tester.runAsync(
      () => container.read(materialEffectsSettingsProvider.future),
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SettingsGeneralContent(onSectionTap: (_) {}),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(switchByTitle(tester, 'Gradient Effects').value, isTrue);
    expect(switchByTitle(tester, 'Frosted Glass Effects').value, isTrue);

    final gradientRow = find.ancestor(
      of: find.text('Gradient Effects'),
      matching: find.byType(CListRow),
    );
    await tester.tap(
      find.descendant(of: gradientRow, matching: find.byType(CSwitch)),
    );
    await tester.pump();
    // 提交链含数据库写入与配置刷新，需要真实异步推进。
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();

    final saved = await tester.runAsync(
      () => database.configDao.getConfigByKey(
        ConfigKey.useGradientEffect,
        true,
      ),
    );
    expect(saved, isFalse);
    expect(switchByTitle(tester, 'Gradient Effects').value, isFalse);
    expect(switchByTitle(tester, 'Frosted Glass Effects').value, isTrue);
  });
}
