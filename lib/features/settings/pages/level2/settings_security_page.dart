import 'dart:async';

import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/services/clipboard/clipboard_service_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/core/settings/device/device_settings_provider.dart';
import 'package:clipshare/core/settings/security/security_settings_provider.dart';
import 'package:clipshare/features/auth/providers/app_lock_provider.dart';
import 'package:clipshare/features/auth/widgets/auth_password_input.dart';
import 'package:clipshare/features/settings/pages/settings_section_view_base.dart';
import 'package:clipshare/features/settings/utils/dh_key_validator.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card_group.dart';
import 'package:clipshare/features/settings/widgets/card/setting_entry.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/utils/crypto.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/dialogs/text_edit_dialog.dart';
import 'package:clipshare/shared/widgets/info_tip_button.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 重新验证时长可选项（分钟），0 表示切后台后立即重验
List<CPickerOption> get _authBackEndTimeSelections => [
  CPickerOption(key: '0', label: l10n.immediately),
  CPickerOption(key: '1', label: '1 ${l10n.minute}'),
  CPickerOption(key: '2', label: '2 ${l10n.minute}'),
  CPickerOption(key: '5', label: '5 ${l10n.minute}'),
  CPickerOption(key: '10', label: '10 ${l10n.minute}'),
  CPickerOption(key: '30', label: '30 ${l10n.minute}'),
];

/// 打开设置应用密码页（二次输入确认），确认后以 MD5 值保存
void _gotoSetPwd(BuildContext context, WidgetRef ref) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => AuthPasswordInput(
        onFinished: (first, second) => first == second,
        onOk: (input) {
          unawaited(_saveAppPassword(ref, input));
          return true;
        },
        again: true,
        showCancelBtn: true,
      ),
    ),
  );
}

/// 保存应用密码（MD5 值）
Future<void> _saveAppPassword(WidgetRef ref, String input) async {
  final configDao = ref.configDao;
  await configDao.addOrUpdate(.appPassword, CryptoUtil.toMD5(input));
  final _ = await ref.refresh(securitySettingsProvider.future);
}

/// 保存 DH 加密密钥并失效相关配置缓存，使传输握手使用新密钥
Future<void> _saveDhEncryptKey(WidgetRef ref, String key) async {
  final configDao = ref.configDao;
  await configDao.addOrUpdate(.dhEncryptKey, key);
  final _ = await ref.refresh(securitySettingsProvider.future);
  final _ = await ref.refresh(deviceSettingsProvider.future);
}

/// 打开修改应用密码流程：已有密码时先验证，验证通过后再设置新密码
void _changeAppPassword(BuildContext context, WidgetRef ref) {
  final appLock = ref.read(appLockProvider.notifier);
  appLock
      .authenticate(
        localizedReason: l10n.authenticationPageTitle,
        lock: false,
      )
      .then((result) {
        if (!context.mounted) {
          return;
        }
        if (result != null) {
          _gotoSetPwd(context, ref);
        }
      });
}

class SettingsSecurityPage extends SettingsSectionView {
  const SettingsSecurityPage({super.key, super.embedded}) : super(section: .security);

  @override
  List<Widget> buildCards(BuildContext context, WidgetRef ref) {
    return [
      SettingCardGroup(
        showHeader: showGroupHeader,
        groupName: l10n.securitySettingsGroupName,
        icon: Icons.fingerprint_outlined,
        cardList: buildSettingEntries(context, ref),
      ),
    ];
  }

  @override
  List<SettingEntry> buildSettingEntries(BuildContext context, WidgetRef ref) {
    final securitySettings = ref.watch(securitySettingsProvider).requireValue;
    final sensitiveFilterEnabled =
        ref.watch(clipboardSettingsProvider).value?.enableSensitiveContentFilter ?? true;
    final configDao = ref.configDao;
    final appPassword = securitySettings.appPassword;
    return [
      SettingCard<bool>(
        searchKeys: const [
          .enableSensitiveContentFilterTitle,
          .enableSensitiveContentFilterDesc,
          .enableSensitiveContentFilterTips,
        ],
        title: Row(
          children: [
            Flexible(
              child: Text(
                l10n.enableSensitiveContentFilterTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 5),
            InfoTipButton(
              text: l10n.enableSensitiveContentFilterTips,
              selectable: true,
            ),
          ],
        ),
        description: Text(l10n.enableSensitiveContentFilterDesc),
        value: sensitiveFilterEnabled,
        action: (v) {
          return CSwitch(
            value: v,
            onChanged: (checked) async {
              await HapticFeedback.mediumImpact();
              final clipboardService = ref.read(clipboardProvider.notifier);
              await clipboardService.setSensitiveContentFilter(checked);
              return true;
            },
          );
        },
      ),
      SettingCard(
        searchKeys: const [
          .securitySettingsEnableSecurityTitle,
          .securitySettingsEnableSecurityDesc,
        ],
        title: Text(
          l10n.securitySettingsEnableSecurityTitle,
          maxLines: 1,
        ),
        description: Text(l10n.securitySettingsEnableSecurityDesc),
        value: securitySettings.useAuthentication,
        action: (v) {
          return CSwitch(
            value: v,
            onChanged: (checked) async {
              HapticFeedback.mediumImpact();
              if (appPassword == null && checked) {
                dialogManager.tips(
                  context,
                  text: l10n.securitySettingsEnableSecurityAppPwdRequiredDialogContent,
                  actions: DialogActions(
                    cancel: const DialogAction(),
                    confirm: DialogAction(
                      text: l10n.securitySettingsEnableSecurityAppPwdRequiredDialogOkText,
                      onPressed: () => _gotoSetPwd(context, ref),
                    ),
                  ),
                );
                // 未设置密码时开关无法开启，写回 false 并让开关回退
                await configDao.addOrUpdate(.useAuthentication, false.toString());
                final _ = await ref.refresh(securitySettingsProvider.future);
                return false;
              }
              await configDao.addOrUpdate(.useAuthentication, checked.toString());
              final _ = await ref.refresh(securitySettingsProvider.future);
              return true;
            },
          );
        },
      ),
      SettingCard(
        searchKeys: const [
          .securitySettingsEnableSecurityAppPwdModifyTitle,
          .createAppPwd,
          .changeAppPwd,
        ],
        title: Text(
          l10n.securitySettingsEnableSecurityAppPwdModifyTitle,
          maxLines: 1,
        ),
        description: Text(appPassword == null ? l10n.createAppPwd : l10n.changeAppPwd),
        value: appPassword,
        action: (v) {
          return CButton(
            onPressed: () {
              if (appPassword == null) {
                _gotoSetPwd(context, ref);
              } else {
                _changeAppPassword(context, ref);
              }
            },
            label: appPassword == null ? l10n.create : l10n.change,
          );
        },
      ),
      SettingCard(
        searchKeys: const [
          .securitySettingsReverificationTitle,
          .securitySettingsReverificationDesc,
          .securitySettingsReverificationValue,
        ],
        title: Text(
          l10n.securitySettingsReverificationTitle,
          maxLines: 1,
        ),
        description: Text(l10n.securitySettingsReverificationDesc),
        value: securitySettings.appRevalidateDuration,
        onTap: () {
          late final DialogController dialog;
          dialog = dialogManager.open(
            context,
            CPickerDialog(
              open: true,
              // 遮罩与模糊由路由过渡绘制，选择器不再叠加一层
              scrim: false,
              title: l10n.securitySettingsReverificationTitle,
              options: _authBackEndTimeSelections,
              selected: [securitySettings.appRevalidateDuration.toString()],
              multiple: false,
              searchable: false,
              cancelText: l10n.dialogCancelText,
              confirmText: l10n.dialogConfirmText,
              onCommit: (keys) async {
                if (keys.isEmpty) {
                  return false;
                }
                final duration = int.parse(keys.single);
                await configDao.addOrUpdate(.appRevalidateDuration, duration.toString());
                final _ = await ref.refresh(securitySettingsProvider.future);
                return true;
              },
              onClose: () => dialog.close(),
            ),
          );
        },
        action: (v) {
          var duration = securitySettings.appRevalidateDuration;
          return Text(
            duration <= 0 ? l10n.immediately : l10n.securitySettingsReverificationValue(duration.toString()),
          );
        },
      ),
      SettingCard<String>(
        searchKeys: const [
          .dhKeySettingName,
          .dhKeySettingDesc,
          .dhKeySettingTips,
          .encryptKey,
        ],
        title: Row(
          children: [
            Text(l10n.dhKeySettingName, maxLines: 1),
            const SizedBox(width: 5),
            InfoTipButton(text: l10n.dhKeySettingTips),
          ],
        ),
        description: Text(l10n.dhKeySettingDesc),
        value: securitySettings.dhEncryptKey,
        action: (v) {
          return CButton(
            label: v.isNullOrEmpty ? l10n.configure : l10n.change,
            onPressed: () {
              if (appPassword == null) {
                dialogManager.tips(
                  context,
                  text: l10n.securitySettingsEnableSecurityAppPwdRequiredDialogContent,
                  actions: DialogActions(
                    cancel: const DialogAction(),
                    confirm: DialogAction(
                      text: l10n.securitySettingsEnableSecurityAppPwdRequiredDialogOkText,
                      onPressed: () => _gotoSetPwd(context, ref),
                    ),
                  ),
                );
                return;
              }

              final appLock = ref.read(appLockProvider.notifier);
              appLock
                  .authenticate(
                    localizedReason: l10n.authenticationPageTitle,
                    lock: false,
                  )
                  .then((result) {
                    if (!context.mounted) {
                      return;
                    }
                    if (result == null) {
                      toast.warn(context, l10n.authFailed);
                      return;
                    }
                    dialogManager.open(
                      context,
                      TextEditDialog(
                        title: l10n.encryptKey,
                        labelText: l10n.pleaseInput,
                        initStr: securitySettings.dhEncryptKey.isEmpty ? '' : securitySettings.dhEncryptKey,
                        verify: (str) {
                          final dhAesKey = ref.read(deviceSettingsProvider).requireValue.dhAesKey;
                          return DhKeyValidator.verify(str, hasCurrentKey: (dhAesKey ?? '').isNotEmpty);
                        },
                        errorText: l10n.encryptKeyErrorTip,
                        onOk: (str) async {
                          if (str.isEmpty) {
                            dialogManager.tips(
                              context,
                              text: l10n.confirmClearEncryptKey,
                              actions: DialogActions(
                                cancel: const DialogAction(),
                                confirm: DialogAction(
                                  onPressed: () async {
                                    await _saveDhEncryptKey(ref, str);
                                    if (!context.mounted) {
                                      return;
                                    }
                                    toast.success(context, l10n.clearSuccess);
                                  },
                                ),
                              ),
                            );
                          } else {
                            await _saveDhEncryptKey(ref, str);
                            if (!context.mounted) {
                              return;
                            }
                            toast.success(context, l10n.saveSuccess);
                          }
                        },
                      ),
                    );
                  });
            },
          );
        },
      ),
    ];
  }
}
