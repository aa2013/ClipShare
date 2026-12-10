import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/services/clipboard/clipboard_service_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/widgets/android_env/android_environment_status_card.dart';
import 'package:clipshare/features/settings/widgets/android_env/clipboard_listening_way_toggle.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card_group.dart';
import 'package:clipshare/features/settings/widgets/general/general_setting_entries.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare_clipboard_listener/enums.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 设置「通用」内容：Android 工作环境 + 状态区与快捷设置。
///
/// 小屏概览页与宽屏「通用」导航页共用同一份内容。
class SettingsGeneralContent extends ConsumerWidget {
  /// 权限提示行、中转状态行等跳转分区：小屏 push 分区页，宽屏切换导航项。
  final ValueChanged<SettingsSection> onSectionTap;

  /// 小屏概览把中转提升为顶部状态入口；宽屏已有独立导航项，不重复展示。
  final bool showForwardStatus;

  const SettingsGeneralContent({
    super.key,
    required this.onSectionTap,
    this.showForwardStatus = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(appLocalizationsProvider);
    final sp = context.cSpacings;
    final entries = buildGeneralSettingEntries(
      context,
      ref,
      onSectionTap: onSectionTap,
      showForwardStatus: showForwardStatus,
    );
    final hasStatus = entries.status.any((entry) => entry.visible);
    final hasQuick = entries.quick.any((entry) => entry.visible);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isAndroid) ...[
          _buildAndroidEnvironmentCards(ref),
          SizedBox(height: sp.sp3),
        ],
        if (hasStatus)
          SettingCardGroup(
            showHeader: false,
            cardList: entries.status,
          ),
        if (hasStatus && hasQuick) const SizedBox(height: 12),
        if (hasQuick)
          SettingCardGroup(
            showHeader: false,
            cardList: entries.quick,
          ),
      ],
    );
  }

  /// Android 剪贴板工作环境状态卡与监听方式切换。
  Widget _buildAndroidEnvironmentCards(WidgetRef ref) {
    final workingMode = ref.watch(clipboardSettingsProvider.select((state) => state.requireValue.workingMode));
    final clipboardListeningWay = ref.watch(clipboardSettingsProvider.select((state) => state.requireValue.listeningWay));
    Future<void> toggleListeningWay(ClipboardListeningWay listeningWay) async {
      // 重启监听的服务通知器在 await 之前取好，避免刷新配置构成 async gap 后再取 ref。
      final clipboardService = ref.read(clipboardProvider.notifier);
      final db = await ref.read(appDbProvider.future);
      await db.configDao.addOrUpdate(.clipboardListeningWay, listeningWay.name);
      //等待配置重新加载完成，确保按切换后的方式重启监听
      final _ = await ref.refresh(clipboardSettingsProvider.future);
      await clipboardService.restartAndroidListening();
    }

    return Column(
      children: [
        const AndroidEnvironmentStatusCard(),
        ClipboardListeningWayToggle(
          workingMode: workingMode,
          listeningWay: clipboardListeningWay,
          onSelected: toggleListeningWay,
        ),
      ],
    );
  }
}
