import 'package:clipshare/core/runtime/app_state/app_state.dart';
import 'package:clipshare/core/runtime/app_state/app_state_provider.dart';
import 'package:clipshare/core/services/permission/permission_info.dart';
import 'package:clipshare/core/services/permission/permission_info_provider.dart';
import 'package:clipshare/core/services/rules/models/rule_state.dart';
import 'package:clipshare/core/services/rules/rules_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/core/settings/material/material_effects_settings.dart';
import 'package:clipshare/core/settings/material/material_effects_settings_provider.dart';
import 'package:clipshare/core/settings/notification/notification_settings.dart';
import 'package:clipshare/core/settings/notification/notification_settings_provider.dart';
import 'package:clipshare/core/settings/quick/quick_settings.dart';
import 'package:clipshare/core/settings/quick/quick_settings_provider.dart';
import 'package:clipshare/core/settings/sync/sync_settings.dart';
import 'package:clipshare/core/settings/sync/sync_settings_provider.dart';
import 'package:clipshare/features/settings/pages/settings_overview.dart';
import 'package:clipshare/features/settings/widgets/search/settings_search_field.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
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
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  /// 构建小屏设置概览页；只读状态全部替换为固定值，隔离数据库与平台通道。
  Widget buildPage() {
    return ProviderScope(
      overrides: [
        appLocalizationsProvider.overrideWithValue(AppLocalizationsEn()),
        appStateProvider.overrideWith(_AppStateNotifier.new),
        permissionInfoProvider.overrideWith(_PermissionNotifier.new),
        rulesExecutorProvider.overrideWith(_RulesNotifier.new),
        quickSettingsProvider.overrideWith((ref) => const QuickSettings()),
        clipboardSettingsProvider.overrideWith((ref) => const ClipboardSettings()),
        notificationSettingsProvider.overrideWith((ref) => const NotificationSettings()),
        syncSettingsProvider.overrideWith((ref) => const SyncSettings()),
        materialEffectsSettingsProvider.overrideWith((ref) => const MaterialEffectsSettings()),
      ],
      child: MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(size: Size(400, 700)),
          child: SettingsOverviewPage(onSectionTap: (_) {}),
        ),
      ),
    );
  }

  testWidgets('小屏设置页搜索框位于滚动内容内并随页面上滑移出视口', (tester) async {
    await tester.pumpWidget(buildPage());
    await tester.pumpAndSettle();

    final scrollView = find.byType(CustomScrollView);
    expect(scrollView, findsOneWidget);
    // 搜索框必须是滚动视图的后代，而不是固定在滚动区外的头部。
    expect(
      find.descendant(of: scrollView, matching: find.byType(SettingsSearchField)),
      findsOneWidget,
    );

    final searchField = find.byType(SettingsSearchField, skipOffstage: false);
    final before = tester.getTopLeft(searchField);
    await tester.drag(scrollView, const Offset(0, -160));
    await tester.pump();

    // 搜索框滚出视口后按 sliver 缓存保留在树中，位置随滚动偏移上移。
    final after = tester.getTopLeft(searchField);
    expect(after.dy, lessThanOrEqualTo(before.dy - 100));
  });
}
