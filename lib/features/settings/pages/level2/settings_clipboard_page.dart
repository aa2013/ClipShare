
import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/runtime/app_state/app_state_provider.dart';
import 'package:clipshare/core/services/clipboard/clipboard_service_provider.dart';
import 'package:clipshare/core/services/permission/permission_info_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/features/settings/enums/settings_search_key.dart';
import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/pages/settings_section_view_base.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card_group.dart';
import 'package:clipshare/features/settings/widgets/card/setting_entry.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/snackbar.dart';
import 'package:clipshare/shared/widgets/dialogs/text_edit_dialog.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SettingsClipboardPage extends SettingsSectionView {
  const SettingsClipboardPage({super.key, super.embedded}) : super(section: SettingsSection.clipboard);

  @override
  List<Widget> buildCards(BuildContext context, WidgetRef ref) {
    return [
      SettingCardGroup(
        showHeader: showGroupHeader,
        groupName: l10n.clipboardSettingsGroupName,
        icon: const Icon(MdiIcons.clipboardOutline),
        cardList: buildSettingEntries(context, ref),
      ),
    ];
  }

  /// 构建剪贴板设置；来源检测保留开启意愿，缺少权限时引导授权。
  @override
  List<SettingEntry> buildSettingEntries(BuildContext context, WidgetRef ref) {
    final clipboardSettings = ref.watch(clipboardSettingsProvider).requireValue;
    final configDao = ref.read(appDbProvider).requireValue.configDao;
    return [
      SettingCard(
        searchKeys: const [
          SettingsSearchKey.stopListeningOnScreenClosedSettingTitle,
          SettingsSearchKey.stopListeningOnScreenClosedSettingDesc,
        ],
        title: Text(
          l10n.stopListeningOnScreenClosedSettingTitle,
          maxLines: 1,
        ),
        description: Text(l10n.stopListeningOnScreenClosedSettingDesc),
        value: clipboardSettings.stopListeningOnScreenClosed,
        show: (v) => isAndroid,
        action: (v) {
          return Switch(
            value: v,
            onChanged: (checked) async {
              await HapticFeedback.mediumImpact();
              await configDao.addOrUpdate(.stopListeningOnScreenClosed, checked.toString());
              final _ = await ref.refresh(clipboardSettingsProvider.future);
            },
          );
        },
      ),
      SettingCard(
        searchKeys: const [
          SettingsSearchKey.clipboardSettingsSourceRecordTitle,
          SettingsSearchKey.clipboardSettingsSourceRecordAndroidDesc,
          SettingsSearchKey.clipboardSettingsSourceRecordTitleTooltip,
        ],
        title: Row(
          children: [
            Text(
              l10n.clipboardSettingsSourceRecordTitle,
              maxLines: 1,
            ),
            if (isAndroid)
              Container(
                margin: const EdgeInsets.only(left: 5),
                child: CTooltip(
                  message: l10n.clipboardSettingsSourceRecordTitleTooltip,
                  child: GestureDetector(
                    child: const MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: Icon(
                        Icons.info_outline,
                        color: Colors.blueGrey,
                        size: 15,
                      ),
                    ),
                    onTap: () {
                      dialogManager.tips(
                        context,
                        text: l10n.clipboardSettingsSourceRecordDialogContent,
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
        description: isAndroid ? Text(l10n.clipboardSettingsSourceRecordAndroidDesc) : null,
        value: clipboardSettings.sourceRecord,
        action: (v) {
          return Switch(
            value: v,
            onChanged: (checked) async {
              await configDao.addOrUpdate(.sourceRecord, checked.toString());
              final _ = await ref.refresh(clipboardSettingsProvider.future);
              if (!isAndroid) {
                return;
              }
              if (!checked) {
                return;
              }
              final appState = ref.read(appStateProvider);
              if (appState.ignoreAccessibility) {
                return;
              }
              await HapticFeedback.mediumImpact();
              final permission = ref.read(permissionInfoProvider).requireValue;
              if (context.mounted && !permission.hasAccessibilityPermission) {
                await dialogManager.tips(
                  context,
                  text: l10n.noAccessibilityPermTips,
                  actions: DialogActions(
                    confirm: DialogAction(
                      text: l10n.goAuthorize,
                      onPressed: () async {
                        try {
                          final permissionNotifier = ref.read(permissionInfoProvider.notifier);
                          await permissionNotifier.requestAccessibilityPermission(context);
                          if (!context.mounted) {
                            return;
                          }
                          // 仅在权限已生效时提示成功，跳转系统设置不代表已经授权。
                          final granted = ref.read(permissionInfoProvider).requireValue.hasAccessibilityPermission;
                          if (granted) {
                            snackbar.success(context, l10n.requestSuccess);
                          }
                        } catch (err, stack) {
                          logger.error('SettingsClipboardPage', err, stack);
                          if (context.mounted) {
                            snackbar.warn(context, l10n.requestFailed);
                          }
                        }
                      },
                    ),
                    cancel: const DialogAction(),
                    neutral: DialogAction(
                      text: l10n.notNow,
                      onPressed: () {
                        final appState = ref.read(appStateProvider.notifier);
                        appState.updateIgnoreAccessibility(true);
                      },
                    ),
                  ),
                );
              }
            },
          );
        },
        show: (v) => !isIOS,
      ),
      SettingCard(
        searchKeys: const [
          SettingsSearchKey.sendBroadcastOnAddData,
          SettingsSearchKey.sendBroadcastOnAddDataDesc,
          SettingsSearchKey.sendBroadcastOnAddDataTips,
        ],
        title: Row(
          children: [
            Text(
              l10n.sendBroadcastOnAddData,
              maxLines: 1,
            ),
            const SizedBox(width: 5),
            CTooltip(
              message: l10n.explain,
              child: GestureDetector(
                child: const MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Icon(
                    Icons.info_outline,
                    color: Colors.blueGrey,
                    size: 15,
                  ),
                ),
                onTap: () {
                  dialogManager.tips(
                    context,
                    selectable: true,
                    text: l10n.sendBroadcastOnAddDataTips(kOnHistoryChangedBroadcastAction),
                  );
                },
              ),
            ),
          ],
        ),
        description: Text(l10n.sendBroadcastOnAddDataDesc),
        value: clipboardSettings.sendBroadcastOnAdd,
        action: (v) {
          return Switch(
            value: v,
            onChanged: (checked) async {
              if (!isAndroid) {
                return;
              }
              await HapticFeedback.mediumImpact();
              await configDao.addOrUpdate(.sendBroadcastOnAdd, checked.toString());
              final _ = await ref.refresh(clipboardSettingsProvider.future);
            },
          );
        },
        show: (v) => isAndroid,
      ),
      SettingCard(
        searchKeys: const [
          SettingsSearchKey.excludePrivateFormat,
          SettingsSearchKey.excludePrivateFormatTips,
        ],
        title: Row(
          children: [
            Text(
              l10n.excludePrivateFormat,
              maxLines: 1,
            ),
            const SizedBox(width: 5),
            GestureDetector(
              onTap: () {
                dialogManager.tips(
                  context,
                  selectable: true,
                  text: l10n.excludePrivateFormatTips,
                );
              },
              child: const MouseRegion(
                cursor: SystemMouseCursors.click,
                child: Icon(
                  Icons.info_outline,
                  color: Colors.blueGrey,
                  size: 15,
                ),
              ),
            ),
          ],
        ),
        description: Text(l10n.excludePrivateFormatDesc),
        value: clipboardSettings.isExcludeFormat,
        action: (v) {
          return Switch(
            value: v,
            onChanged: (checked) async {
              if (!isWindows) {
                return;
              }
              await HapticFeedback.mediumImpact();
              await configDao.addOrUpdate(.excludeFormat, checked.toString());
              final clipboardService = ref.read(clipboardProvider.notifier);
              await clipboardService.setExcludeFormat(checked);
            },
          );
        },
        show: (v) => isWindows,
      ),
      SettingCard(
        searchKeys: const [
          SettingsSearchKey.recordMaxLength,
          SettingsSearchKey.recordMaxLengthTips,
          SettingsSearchKey.noLimits,
          SettingsSearchKey.length,
        ],
        title: Text(
          l10n.recordMaxLength,
          maxLines: 1,
        ),
        description: Text(l10n.recordMaxLengthTips),
        value: clipboardSettings.recordMaxLength,
        action: (v) {
          if (v <= 0) {
            return Text(l10n.noLimits);
          }
          return Text('$v ${l10n.unitWord}');
        },
        onTap: () {
          dialogManager.open(
            context,
            TextEditDialog(
              title: l10n.recordMaxLength,
              labelText: l10n.length,
              initStr: "${clipboardSettings.recordMaxLength <= 0 ? '' : clipboardSettings.recordMaxLength}",
              verify: (str) {
                var n = int.tryParse(str);
                if (n == null || n < 0) return false;
                return true;
              },
              errorText: l10n.mustGreaterThanZero,
              onOk: (limit) async {
                final _ = limit.toInt();
                await configDao.addOrUpdate(.recordMaxLength, limit.toString());
                final _ = await ref.refresh(clipboardSettingsProvider.future);
              },
            ),
          );
        },
      ),
    ];
  }
}
