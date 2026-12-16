import 'package:clipshare/core/constants/default_settings_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/platform/channels/android/android_channel_provider.dart';
import 'package:clipshare/core/platform/desktop/window/main_window_provider.dart';
import 'package:clipshare/core/settings/preference/preference_settings_provider.dart';
import 'package:clipshare/features/settings/pages/settings_section_view_base.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card_group.dart';
import 'package:clipshare/features/settings/widgets/card/setting_entry.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/size_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/src/core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart';

class SettingsPreferencePage extends SettingsSectionView {
  const SettingsPreferencePage({
    super.key,
    super.embedded,
  }) : super(section: .preference);

  @override
  List<Widget> buildCards(BuildContext context, WidgetRef ref) {
    return [
      SettingCardGroup(
        showHeader: false,
        cardList: buildCommonEntries(context, ref),
      ),
      const SizedBox(height: 12),
      SettingCardGroup(
        showHeader: showGroupHeader,
        groupName: l10n.preference,
        icon: const Icon(Icons.tune),
        cardList: buildPopupEntries(context, ref),
      ),
    ];
  }

  @override
  List<SettingEntry> buildSettingEntries(BuildContext context, WidgetRef ref) {
    return [
      ...buildCommonEntries(context, ref),
      ...buildPopupEntries(context, ref),
    ];
  }

  List<SettingEntry> buildCommonEntries(BuildContext context, WidgetRef ref) {
    final preference = ref.watch(preferenceSettingsProvider).requireValue;
    final configDao = ref.configDao;
    return [
      SettingCard(
        searchKeys: const [
          .preferenceSettingsRememberWindowSize,
          .preferenceSettingsWindowSizeRecordValue,
          .preferenceSettingsWindowSizeDefaultValue,
        ],
        title: Text(
          l10n.preferenceSettingsRememberWindowSize,
        ),
        description: Text(
          "${preference.rememberWindowSize ? "${l10n.preferenceSettingsWindowSizeRecordValue}: ${preference.windowSize.str}，" : ""}${l10n.preferenceSettingsWindowSizeDefaultValue}: ${defaultWindowSize.str}",
        ),
        value: preference.rememberWindowSize,
        action: (v) => CSwitch(
          value: v,
          onChanged: (checked) async {
            await HapticFeedback.mediumImpact();
            await configDao.addOrUpdate(.rememberWindowSize, checked.toString());
            final window = ref.read(mainWindowProvider);
            final size = window?.size.toSize() ?? defaultWindowSize;
            await configDao.addOrUpdate(.windowSize, size.str);
            final _ = await ref.refresh(preferenceSettingsProvider.future);
            //todo linux是否有效？
            return true;
          },
        ),
        show: (v) => isWindows || isMacOS,
      ),
      SettingCard(
        searchKeys: const [
          .showOnRecentTasks,
          .showOnRecentTasksDesc,
        ],
        title: Text(l10n.showOnRecentTasks),
        description: Text(l10n.showOnRecentTasksDesc),
        value: preference.showOnRecentTasks,
        action: (v) {
          return CSwitch(
            value: v,
            onChanged: (checked) async {
              await HapticFeedback.mediumImpact();
              final androidChannel = ref.read(androidChannelProvider.notifier);
              final applied = await androidChannel.showOnRecentTasks(checked);
              if (!applied) {
                return false;
              }
              await configDao.addOrUpdate(.showOnRecentTasks, checked.toString());
              final _ = await ref.refresh(preferenceSettingsProvider.future);
              return true;
            },
          );
        },
        show: (v) => isAndroid,
      ),
      SettingCard(
        searchKeys: const [
          .showMoreItemsInRow,
          .showMoreItemsInRowDesc,
        ],
        title: Text(l10n.showMoreItemsInRow),
        description: Text(l10n.showMoreItemsInRowDesc),
        value: preference.showMoreItemsInRow,
        action: (v) {
          return CSwitch(
            value: v,
            onChanged: (checked) async {
              await HapticFeedback.mediumImpact();
              await configDao.addOrUpdate(.showMoreItemsInRow, checked.toString());
              final _ = await ref.refresh(preferenceSettingsProvider.future);
              return true;
            },
          );
        },
      ),
      SettingCard(
        searchKeys: const [
          .quickBarOverlayAutoWidth,
          .quickBarOverlayAutoWidthDesc,
        ],
        title: Text(l10n.quickBarOverlayAutoWidth),
        description: Text(l10n.quickBarOverlayAutoWidthDesc),
        value: preference.quickBarOverlayAutoWidth,
        action: (v) {
          return CSwitch(
            value: v,
            onChanged: (checked) async {
              await HapticFeedback.mediumImpact();
              await configDao.addOrUpdate(.quickBarOverlayAutoWidth, checked.toString());
              final _ = await ref.refresh(preferenceSettingsProvider.future);
              return true;
            },
          );
        },
        show: (v) => isMobile,
      ),
    ];
  }

  List<SettingEntry> buildPopupEntries(BuildContext context, WidgetRef ref) {
    final preference = ref.watch(preferenceSettingsProvider).requireValue;
    final configDao = ref.configDao;
    return [
      //弹窗记住上次位置
      SettingCard(
        searchKeys: const [
          .preferenceSettingsRecordsDialogLocation,
          .rememberLastPos,
          .followMousePos,
        ],
        title: Text(
          l10n.preferenceSettingsRecordsDialogLocation,
        ),
        description: Text('${l10n.current}: ${preference.recordHistoryDialogPosition ? l10n.rememberLastPos : l10n.followMousePos}'),
        value: preference.recordHistoryDialogPosition,
        action: (v) => CSwitch(
          value: v,
          onChanged: (checked) async {
            await HapticFeedback.mediumImpact();
            await configDao.addOrUpdate(.recordHistoryDialogPosition, checked.toString());
            if (checked) {
              await configDao.addOrUpdate(.historyDialogPosition, '');
            }
            final _ = await ref.refresh(preferenceSettingsProvider.future);
            return true;
          },
        ),
        show: (v) => isDesktop,
      ),
      //弹窗记住上次尺寸
      SettingCard(
        searchKeys: const [
          .preferenceSettingsRecordsDialogSize,
        ],
        title: Text(
          l10n.preferenceSettingsRecordsDialogSize,
        ),
        value: preference.rememberPopupWindowSize,
        action: (v) => CSwitch(
          value: v,
          onChanged: (checked) async {
            await HapticFeedback.mediumImpact();
            await configDao.addOrUpdate(.rememberPopupWindowSize, checked.toString());
            final _ = await ref.refresh(preferenceSettingsProvider.future);
            return true;
          },
        ),
        show: (v) => isDesktop,
      ),
      SettingCard(
        searchKeys: const [
          .preferenceSettingsAutoClosePopupOnBlurTitle,
          .preferenceSettingsAutoClosePopupOnBlurDesc,
        ],
        title: Text(l10n.preferenceSettingsAutoClosePopupOnBlurTitle),
        description: Text(l10n.preferenceSettingsAutoClosePopupOnBlurDesc),
        value: preference.autoClosePopupOnBlur,
        action: (v) => CSwitch(
          value: v,
          onChanged: (checked) async {
            await HapticFeedback.mediumImpact();
            await configDao.addOrUpdate(.autoClosePopupOnBlur, checked.toString());
            final _ = await ref.refresh(preferenceSettingsProvider.future);
            return true;
          },
        ),
        show: (v) => isDesktop,
      ),
      SettingCard(
        searchKeys: const [
          .closeOnSameHotKeyTitle,
          .closeOnSameHotKeyDesc,
        ],
        title: Text(l10n.closeOnSameHotKeyTitle),
        description: Text(l10n.closeOnSameHotKeyDesc),
        value: preference.closeOnSameHotKey,
        action: (v) {
          return CSwitch(
            value: v,
            onChanged: (checked) async {
              await HapticFeedback.mediumImpact();
              await configDao.addOrUpdate(.closeOnSameHotKey, checked.toString());
              final _ = await ref.refresh(preferenceSettingsProvider.future);
              return true;
            },
          );
        },
        show: (v) => isDesktop,
      ),
      SettingCard(
        searchKeys: const [
          .clickToPasteTitle,
          .clickToPasteDescSingle,
          .clickToPasteDescDouble,
        ],
        title: Text(l10n.clickToPasteTitle),
        description: Text(preference.clickToPaste ? l10n.clickToPasteDescSingle : l10n.clickToPasteDescDouble),
        value: preference.clickToPaste,
        action: (v) {
          return CSwitch(
            value: v,
            onChanged: (checked) async {
              await HapticFeedback.mediumImpact();
              await configDao.addOrUpdate(.clickToPaste, checked.toString());
              final _ = await ref.refresh(preferenceSettingsProvider.future);
              return true;
            },
          );
        },
        show: (v) => isDesktop,
      ),
    ];
  }
}
