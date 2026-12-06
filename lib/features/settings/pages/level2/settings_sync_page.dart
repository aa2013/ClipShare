import 'dart:async';
import 'dart:io';
import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/dao/config_dao.dart';
import 'package:clipshare/core/platform/android/screenshot_detect_provider.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/permission/permission_handler_facade.dart';
import 'package:clipshare/core/services/permission/permission_helper.dart';
import 'package:clipshare/core/settings/app_paths/app_paths_provider.dart';
import 'package:clipshare/core/settings/sync/sync_settings_provider.dart';
import 'package:clipshare/features/settings/enums/settings_search_key.dart';
import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/pages/settings_section_view_base.dart';
import 'package:clipshare/features/settings/utils/store_path_config.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card_group.dart';
import 'package:clipshare/features/settings/widgets/card/setting_entry.dart';
import 'package:clipshare/features/settings/widgets/dialog/outdate_time_input_dialog.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/config_key.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/file_util.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_file_plus/open_file_plus.dart';

class SettingsSyncPage extends SettingsSectionView {
  const SettingsSyncPage({super.key, super.embedded}) : super(section: SettingsSection.sync);

  @override
  List<Widget> buildCards(BuildContext context, WidgetRef ref) {
    return [
      SettingCardGroup(
        showHeader: showGroupHeader,
        groupName: l10n.syncSettingsGroupName,
        icon: const Icon(Icons.sync_rounded),
        cardList: buildSettingEntries(context, ref),
      ),
    ];
  }

  @override
  List<SettingEntry> buildSettingEntries(BuildContext context, WidgetRef ref) {
    final syncSettings = ref.watch(syncSettingsProvider).requireValue;
    final appPaths = ref.watch(appPathsProvider).requireValue;
    final localDeviceInfo = ref.read(localDeviceInfoProvider).requireValue;
    final configDao = ref.watch(appDbProvider).requireValue.configDao;
    final rootStorePath = appPaths.rootStorePath;
    final androidOsVersion = localDeviceInfo.androidOsVersion;
    return [
      SettingCard(
        searchKeys: const [
          SettingsSearchKey.syncSettingsAutoSyncMissingDataTitle,
          SettingsSearchKey.syncSettingsAutoSyncMissingDataDesc,
        ],
        title: Text(
          l10n.syncSettingsAutoSyncMissingDataTitle,
          maxLines: 1,
        ),
        description: Text(l10n.syncSettingsAutoSyncMissingDataDesc),
        value: syncSettings.autoSyncMissingData,
        show: (v) => true,
        action: (v) {
          return CSwitch(
            value: v,
            onChanged: (checked) async {
              await HapticFeedback.mediumImpact();
              await configDao.addOrUpdate(.autoSyncMissingData, checked.toString());
              final _ = await ref.refresh(syncSettingsProvider.future);
              return true;
            },
          );
        },
      ),
      SettingCard(
        searchKeys: const [
          SettingsSearchKey.recopyOnScreenUnlockedTitle,
          SettingsSearchKey.recopyOnScreenUnlockedTitleDesc,
        ],
        title: Text(
          l10n.recopyOnScreenUnlockedTitle,
          maxLines: 1,
        ),
        description: Text(l10n.recopyOnScreenUnlockedTitleDesc),
        value: syncSettings.reCopyOnScreenUnlocked,
        show: (v) => isAndroid,
        action: (v) {
          return CSwitch(
            value: v,
            onChanged: (checked) async {
              await HapticFeedback.mediumImpact();
              await configDao.addOrUpdate(.recopyOnScreenUnlocked, checked.toString());
              final _ = await ref.refresh(syncSettingsProvider.future);
              return true;
            },
          );
        },
      ),
      SettingCard(
        searchKeys: const [
          SettingsSearchKey.syncSettingsStoreImg2PicturesTitle,
          SettingsSearchKey.syncSettingsStoreImg2PicturesDesc,
        ],
        title: Text(
          l10n.syncSettingsStoreImg2PicturesTitle,
          maxLines: 1,
        ),
        description: Text(l10n.syncSettingsStoreImg2PicturesDesc(appName)),
        value: syncSettings.saveToPictures,
        action: (v) {
          return CSwitch(
            value: v,
            onChanged: (checked) async {
              await HapticFeedback.mediumImpact();
              if (checked) {
                if (isAndroid) {
                  var path = '$androidPicturesPath/$appName';
                  var res = await PermissionHelper.testAndroidStoragePerm(rootStorePath, androidOsVersion, path);
                  if (res) {
                    await _setSaveToPictures(ref, configDao, true);
                    return true;
                  }
                  if (!context.mounted) {
                    return false;
                  }
                  final decision = Completer<bool>();
                  DialogController? dialog;
                  dialog = await dialogManager.tips(
                    context,
                    text: l10n.syncSettingsStoreImg2PicturesNoPermText,
                    autoDismiss: false,
                    actions: DialogActions(
                      cancel: DialogAction(
                        onPressed: () async {
                          await dialog?.close();
                          if (!decision.isCompleted) {
                            decision.complete(false);
                          }
                        },
                      ),
                      confirm: DialogAction(
                        text: l10n.dialogAuthorizationButtonText,
                        onPressed: () async {
                          await dialog?.close();
                          await PermissionHelper.reqAndroidStoragePerm(rootStorePath, androidOsVersion, path);
                          final granted = await PermissionHelper.testAndroidStoragePerm(rootStorePath, androidOsVersion, path);
                          await _setSaveToPictures(ref, configDao, granted);
                          if (!granted && context.mounted) {
                            await dialogManager.tips(
                              context,
                              text: l10n.syncSettingsStoreImg2PicturesCancelPerm,
                            );
                          }
                          if (!decision.isCompleted) {
                            decision.complete(granted);
                          }
                        },
                      ),
                    ),
                  );
                  if (dialog == null) {
                    return false;
                  }
                  // 开关保持 loading 直到用户完成授权，最终状态取实际权限结果
                  return decision.future;
                } else {
                  if (!await PermissionHelper.checkIOSPhotoPermission() && !await PermissionHelper.reqIOSPhotoPermission()) {
                    await _setSaveToPictures(ref, configDao, false);
                    if (!context.mounted) {
                      return false;
                    }
                    await dialogManager.tips(
                      context,
                      text: l10n.noPhotoPermission,
                      actions: const DialogActions(
                        confirm: DialogAction(
                          onPressed: openAppSettings,
                        ),
                      ),
                    );
                    return false;
                  } else {
                    await _setSaveToPictures(ref, configDao, true);
                    return true;
                  }
                }
              } else {
                await _setSaveToPictures(ref, configDao, false);
                return true;
              }
            },
          );
        },
        show: (v) => isAndroid || isIOS,
      ),
      SettingCard(
        searchKeys: const [
          SettingsSearchKey.syncSettingsStoreImagePathTitle,
        ],
        title: Text(
          l10n.syncSettingsStoreImagePathTitle,
          maxLines: 1,
        ),
        description: Text(appPaths.imageStorePath),
        value: false,
        show: (v) => isAndroid && !syncSettings.saveToPictures,
        action: (v) => _buildStorePathAction(
          context,
          ref,
          configDao,
          .imageStorePath,
          appPaths.imageStorePathCustomized,
        ),
      ),
      SettingCard(
        searchKeys: const [
          SettingsSearchKey.syncSettingsStoreFilePathTitle,
        ],
        title: Text(
          l10n.syncSettingsStoreFilePathTitle,
          maxLines: 1,
        ),
        description: Visibility(
          visible: isDesktop,
          replacement: Text(appPaths.fileStorePath),
          child: CTooltip(
            message: l10n.doubleClick2OpenPath,
            child: Text(appPaths.fileStorePath),
          ),
        ),
        value: false,
        action: (v) => _buildStorePathAction(
          context,
          ref,
          configDao,
          .fileStorePath,
          appPaths.fileStorePathCustomized,
        ),
        onDoubleTap: () async {
          final dir = Directory(appPaths.fileStorePath);
          if (!await dir.exists()) {
            await dir.create(recursive: true);
          }
          await OpenFile.open(appPaths.fileStorePath);
        },
      ),
      SettingCard(
        searchKeys: const [
          SettingsSearchKey.syncSettingsAutoCopyImgTitle,
          SettingsSearchKey.syncSettingsAutoCopyImgDesc,
        ],
        title: Text(
          l10n.syncSettingsAutoCopyImgTitle,
          maxLines: 1,
        ),
        description: Text(l10n.syncSettingsAutoCopyImgDesc),
        show: (v) => true,
        value: syncSettings.autoCopyImageAfterSync,
        action: (v) {
          return CSwitch(
            value: v,
            onChanged: (checked) async {
              await configDao.addOrUpdate(
                .autoCopyImageAfterSync,
                checked.toString(),
              );
              final _ = await ref.refresh(syncSettingsProvider.future);
              return true;
            },
          );
        },
      ),
      SettingCard(
        searchKeys: const [
          SettingsSearchKey.syncSettingsAutoCopyScreenShotTitle,
          SettingsSearchKey.syncSettingsAutoCopyScreenShotDesc,
        ],
        title: Text(
          l10n.syncSettingsAutoCopyScreenShotTitle,
          maxLines: 1,
        ),
        description: Text(l10n.syncSettingsAutoCopyScreenShotDesc),
        show: (v) => isAndroid,
        value: syncSettings.autoCopyImageAfterScreenShot,
        action: (v) {
          return CSwitch(
            value: v,
            onChanged: (checked) async {
              await configDao.addOrUpdate(
                .autoCopyImageAfterScreenShot,
                checked.toString(),
              );
              final _ = await ref.refresh(syncSettingsProvider.future);
              final screenshotDetector = ref.read(screenshotDetectProvider.notifier);
              if (checked) {
                screenshotDetector.startListenScreenshot();
              } else {
                screenshotDetector.stopListenScreenshot();
              }
              return true;
            },
          );
        },
      ),
      SettingCard<int>(
        searchKeys: const [
          SettingsSearchKey.syncOutDateSettingTitle,
          SettingsSearchKey.syncOutDateSettingDesc,
        ],
        title: Text(l10n.syncOutDateSettingTitle),
        description: Text(l10n.syncOutDateSettingDesc),
        value: syncSettings.syncOutdateLimitTime,
        action: (v) => Text(v == 0 ? l10n.noLimits : v.timeSpanStr),
        onTap: () {
          dialogManager.open(
            context,
            OutdateTimeInputDialog(
              initValue: syncSettings.syncOutdateLimitTime,
              onConfirm: (value) async {
                await configDao.addOrUpdate(.syncOutdateLimitTime, value.toString());
                final _ = await ref.refresh(syncSettingsProvider.future);
              },
            ),
          );
        },
      ),
    ];
  }

  /// 存储路径设置卡的操作区：选择目录，已自定义路径时额外提供恢复默认入口。
  ///
  /// [customized] 表示当前路径来自用户配置；为 false 时已在使用平台默认目录，
  /// 不再展示恢复入口。
  Widget _buildStorePathAction(
    BuildContext context,
    WidgetRef ref,
    ConfigDao configDao,
    ConfigKey key,
    bool customized,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextButton(
          onPressed: () async {
            final result = await FileUtil.pickWritableDirectory();
            if (result.isUnwritable) {
              if (!context.mounted) {
                return;
              }
              unawaited(dialogManager.tips(context, text: l10n.unWriteablePathTips));
              return;
            }
            if (result.path != null) {
              await saveStorePath(ref, configDao, key, result.path!);
            }
          },
          child: Text(
            l10n.selection,
            maxLines: 1,
          ),
        ),
        if (customized)
          CIconButton(
            tooltip: l10n.dialogRestoreDefaultText,
            icon: const Icon(MdiIcons.restore),
            onPressed: () async {
              await saveStorePath(ref, configDao, key, unsetStorePath);
            },
          ),
      ],
    );
  }

  Future<void> _setSaveToPictures(WidgetRef ref, ConfigDao configDao, bool saveToPictures) async {
    await configDao.addOrUpdate(.saveToPictures, saveToPictures.toString());
    final _ = await ref.refresh(syncSettingsProvider.future);
  }
}
