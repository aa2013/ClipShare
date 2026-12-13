import 'package:clipshare/core/runtime/app_state/app_state.dart';
import 'package:clipshare/core/runtime/app_state/app_state_provider.dart';
import 'package:clipshare/core/services/permission/permission_info.dart';
import 'package:clipshare/core/services/permission/permission_info_provider.dart';
import 'package:clipshare/core/services/rules/models/rule_state.dart';
import 'package:clipshare/core/services/rules/rules_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/core/settings/notification/notification_settings.dart';
import 'package:clipshare/core/settings/notification/notification_settings_provider.dart';
import 'package:clipshare/core/settings/quick/quick_settings.dart';
import 'package:clipshare/core/settings/quick/quick_settings_provider.dart';
import 'package:clipshare/core/settings/sync/sync_settings.dart';
import 'package:clipshare/core/settings/sync/sync_settings_provider.dart';
import 'package:clipshare/features/settings/widgets/general/general_setting_entries.dart';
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

  /// 在真实 BuildContext 下收集通用页可搜索项。
  Widget buildProbe(List<String> titles) {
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
      ],
      child: MaterialApp(
        home: Consumer(
          builder: (context, ref, _) {
            final items = buildGeneralSettingSearchItems(context, ref);
            titles.addAll(items.map((item) => item.title));
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  testWidgets('通用快捷设置补齐搜索索引', (tester) async {
    final titles = <String>[];
    await tester.pumpWidget(buildProbe(titles));

    expect(titles, containsAll(['Run at Startup', 'Start Minimized', 'Language']));
    // 权限正常时概览不显示权限提示行，也不应出现在搜索结果里。
    expect(titles, isNot(contains('Permissions')));
  });
}
