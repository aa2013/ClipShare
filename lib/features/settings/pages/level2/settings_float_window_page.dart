import 'dart:async';

import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/platform/channels/android/android_channel_provider.dart';
import 'package:clipshare/core/settings/float/float_window_settings_provider.dart';
import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/pages/settings_section_view_base.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card_group.dart';
import 'package:clipshare/features/settings/widgets/card/setting_entry.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/constants/ui_constants.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/file_util.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/widgets/base/dialog_footer_row.dart';
import 'package:clipshare_clipboard_listener/clipboard_manager.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class SettingsFloatWindowPage extends SettingsSectionView {
  const SettingsFloatWindowPage({super.key, super.embedded}) : super(section: .floatWindow);

  static const tag = 'SettingsFloatWindowPage';
  static const _colorSyncDebounce = Duration(milliseconds: 32);
  static const _defaultHandleColor = Color(defaultHistoryFloatHandleColor);

  @override
  List<Widget> buildCards(BuildContext context, WidgetRef ref) {
    return [
      SettingCardGroup(
        showHeader: showGroupHeader,
        groupName: SettingsSection.floatWindow.title,
        icon: Icon(SettingsSection.floatWindow.icon),
        cardList: buildSettingEntries(context, ref),
      ),
    ];
  }

  @override
  List<SettingEntry> buildSettingEntries(BuildContext context, WidgetRef ref) {
    final androidChannel = ref.read(androidChannelProvider.notifier);
    final floatWindowSettings = ref.watch(floatWindowSettingsProvider).requireValue;
    final configDao = ref.configDao;
    return [
      SettingCard(
        searchKeys: const [
          .commonSettingsEnhanceBackgroundKeepAliveTitle,
          .commonSettingsEnhanceBackgroundKeepAliveDesc,
        ],
        title: Text(l10n.commonSettingsEnhanceBackgroundKeepAliveTitle),
        description: Text(l10n.commonSettingsEnhanceBackgroundKeepAliveDesc),
        value: floatWindowSettings.enhanceBackgroundKeepAlive,
        action: (v) => CSwitch(
          value: v,
          onChanged: (checked) async {
            await HapticFeedback.mediumImpact();
            if (checked) {
              final hasPermission = await androidChannel.checkAlertWindowPermission();
              if (!hasPermission) {
                await androidChannel.grantAlertWindowPermission();
                return false;
              }
              await androidChannel.showKeepAliveFloatWindow();
            } else {
              await androidChannel.closeKeepAliveFloatWindow();
            }
            await configDao.addOrUpdate(.enhanceBackgroundKeepAlive, checked.toString());
            final _ = await ref.refresh(floatWindowSettingsProvider.future);
            return true;
          },
        ),
        show: (v) => isAndroid,
      ),
      SettingCard(
        searchKeys: const [
          .commonSettingsShowHistoriesFloatWindow,
          .commonSettingsShowHistoriesFloatWindowTips,
          .commonSettingsHistoriesFloatWindowHandleWidthValue,
        ],
        title: Row(
          children: [
            Text(
              l10n.commonSettingsShowHistoriesFloatWindow,
              maxLines: 1,
            ),
            const SizedBox(width: 5),
            GestureDetector(
              onTap: () {
                dialogManager.tips(
                  context,
                  text: l10n.commonSettingsShowHistoriesFloatWindowTips,
                );
              },
              child: const Icon(
                Icons.info_outline,
                color: Colors.blueGrey,
                size: 15,
              ),
            ),
          ],
        ),
        description: _HistoryFloatHandleWidthRow(
          width: floatWindowSettings.historyFloatHandleWidth,
          enabled: floatWindowSettings.showHistoryFloat,
        ),
        value: floatWindowSettings.showHistoryFloat,
        action: (v) => CSwitch(
          value: v,
          onChanged: (checked) async {
            if (checked) {
              await androidChannel.showHistoryFloatWindow();
              // 悬浮窗服务每次显示都会重建实例，需按当前配置重新应用位置锁定。
              await androidChannel.lockHistoryFloatLoc(
                floatWindowSettings.lockHistoryFloatLoc,
              );
            } else {
              await androidChannel.closeHistoryFloatWindow();
            }
            await HapticFeedback.mediumImpact();
            await configDao.addOrUpdate(.showHistoryFloat, checked.toString());
            final _ = await ref.refresh(floatWindowSettingsProvider.future);
            return true;
          },
        ),
        show: (v) => isAndroid,
      ),
      SettingCard(
        searchKeys: const [
          .commonSettingsHistoriesFloatWindowHandleColor,
          .commonSettingsHistoriesFloatWindowHandleColorTips,
        ],
        title: Text(l10n.commonSettingsHistoriesFloatWindowHandleColor),
        description: Text(l10n.commonSettingsHistoriesFloatWindowHandleColorTips),
        value: floatWindowSettings.historyFloatHandleColor,
        onTap: () => _showHandleColorDialog(context, ref),
        action: (v) => Row(
          children: [
            _HandleColorPreview(color: Color(v)),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right_rounded, color: Colors.blueGrey),
          ],
        ),
        show: (v) => isAndroid && floatWindowSettings.showHistoryFloat,
      ),
      SettingCard(
        searchKeys: const [
          .commonSettingsHistoriesFloatWindowHandleAlphaToWholeHandle,
          .commonSettingsHistoriesFloatWindowHandleAlphaToWholeHandleTips,
        ],
        title: Text(
          l10n.commonSettingsHistoriesFloatWindowHandleAlphaToWholeHandle,
        ),
        description: Text(
          l10n.commonSettingsHistoriesFloatWindowHandleAlphaToWholeHandleTips,
        ),
        value: floatWindowSettings.historyFloatHandleApplyAlphaToWholeHandle,
        action: (v) => CSwitch(
          value: v,
          onChanged: (checked) async {
            await HapticFeedback.mediumImpact();
            await configDao.addOrUpdate(.historyFloatHandleApplyAlphaToWholeHandle, checked.toString());
            await androidChannel.setHistoryFloatHandleApplyAlphaToWholeHandle(
              checked,
            );
            final _ = await ref.refresh(floatWindowSettingsProvider.future);
            return true;
          },
        ),
        show: (v) => isAndroid && floatWindowSettings.showHistoryFloat,
      ),
      SettingCard(
        searchKeys: const [
          .commonSettingsLockHistoriesFloatWindowPosition,
        ],
        title: Text(
          l10n.commonSettingsLockHistoriesFloatWindowPosition,
        ),
        value: floatWindowSettings.lockHistoryFloatLoc,
        action: (v) => CSwitch(
          value: v,
          onChanged: (checked) async {
            await HapticFeedback.mediumImpact();
            await androidChannel.lockHistoryFloatLoc(checked);
            await configDao.addOrUpdate(.lockHistoryFloatLoc, checked.toString());
            final _ = await ref.refresh(floatWindowSettingsProvider.future);
            return true;
          },
        ),
        show: (v) => isAndroid && floatWindowSettings.showHistoryFloat,
      ),
      SettingCard(
        searchKeys: const [
          .enablePIP,
          .enablePIPTip,
        ],
        title: Text(l10n.enablePIP, maxLines: 1),
        description: Text(l10n.enablePIPTip, maxLines: 1),
        value: floatWindowSettings.enablePIP,
        padding: const EdgeInsets.all(16),
        action: (v) {
          return CSwitch(
            value: v,
            onChanged: (checked) async {
              await HapticFeedback.mediumImpact();
              await configDao.addOrUpdate(.enablePIP, checked.toString());
              if (checked) {
                final tempPath = await FileUtil.copyAssetToTemp(iosPIPDefaultVideoPath);
                final result = await clipboardManager.startPIP(tempPath);
                logger.debug(tag, 'start pip $result');
              } else {
                final result = await clipboardManager.stopPIP();
                logger.debug(tag, 'stop pip $result');
              }
              final _ = await ref.refresh(floatWindowSettingsProvider.future);
              return true;
            },
          );
        },
        show: (v) => isIOS,
      ),
    ];
  }

  void _showHandleColorDialog(BuildContext context, WidgetRef ref) {
    final floatWindowSettings = ref.watch(floatWindowSettingsProvider).requireValue;
    final initialColor = Color(floatWindowSettings.historyFloatHandleColor);
    var pickerColor = initialColor;
    var finalColorValue = initialColor.toARGB32();
    DialogController? dialogController;
    Timer? syncTimer;
    final androidChannel = ref.read(androidChannelProvider.notifier);
    final configDao = ref.configDao;

    void syncNativeColor(Color color) {
      syncTimer?.cancel();
      syncTimer = Timer(_colorSyncDebounce, () {
        // Sync the Android overlay while the user drags the RGBA picker.
        androidChannel.setHistoryFloatHandleColor(color.toARGB32());
      });
    }

    void applyFinalColor() {
      syncTimer?.cancel();
      // Always restore the persisted value after the dialog disappears.
      androidChannel.setHistoryFloatHandleColor(finalColorValue);
    }

    dialogController = dialogManager.open(
      context,
      SafeArea(
        child: StatefulBuilder(
          builder: (context, setState) {
            return CDialogPanel(
              title: l10n.commonSettingsHistoriesFloatWindowHandleColor,
              maxWidth: dialogFormMaxWidth,
              maxHeight: context.screenHeight * dialogMaxHeightRatio,
              body: SingleChildScrollView(
                child: ColorPicker(
                  pickerColor: pickerColor,
                  enableAlpha: true,
                  labelTypes: const [],
                  portraitOnly: true,
                  hexInputBar: true,
                  onColorChanged: (color) {
                    // Avoid rebuilding the picker on every drag, otherwise pure
                    // white loses its HSV hue and the hue slider appears stuck.
                    pickerColor = color;
                    syncNativeColor(color);
                  },
                ),
              ),
              actions: [
                DialogFooterRow(
                  leading: [
                    CButton(
                      onPressed: () {
                        setState(() {
                          // Restore the shared default preview without persisting until confirm.
                          pickerColor = _defaultHandleColor;
                        });
                        syncNativeColor(_defaultHandleColor);
                      },
                      label: l10n.dialogRestoreDefaultText,
                    ),
                  ],
                  actions: [
                    CButton(
                      onPressed: () {
                        dialogController?.close();
                      },
                      label: l10n.dialogCancelText,
                    ),
                    CButton(
                      onPressed: () async {
                        finalColorValue = pickerColor.toARGB32();
                        await configDao.addOrUpdate(.historyFloatHandleColor, finalColorValue.toString());
                        final _ = await ref.refresh(floatWindowSettingsProvider.future);
                        await dialogController?.close();
                      },
                      label: l10n.dialogConfirmText,
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
    dialogController.future.whenComplete(applyFinalColor);
  }
}

/// 历史悬浮窗把手宽度滑杆行。
///
/// 拖动期间只更新本地预览值，松手后才下发原生、写入配置并等待 provider 重建。
class _HistoryFloatHandleWidthRow extends ConsumerStatefulWidget {
  const _HistoryFloatHandleWidthRow({
    required this.width,
    required this.enabled,
  });

  /// 已持久化的把手宽度。
  final int width;

  /// 悬浮窗关闭时滑杆不可用。
  final bool enabled;

  @override
  ConsumerState<_HistoryFloatHandleWidthRow> createState() => _HistoryFloatHandleWidthRowState();
}

class _HistoryFloatHandleWidthRowState extends ConsumerState<_HistoryFloatHandleWidthRow> {
  /// 交互中的本地预览宽度，保证圆点、气泡与右侧数值跟手。
  late double _previewWidth = widget.width.toDouble();

  /// 交互标记：为 true 时不用 provider 回流的值覆盖本地预览。
  bool _interacting = false;

  @override
  void didUpdateWidget(covariant _HistoryFloatHandleWidthRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_interacting && oldWidget.width != widget.width) {
      _previewWidth = widget.width.toDouble();
    }
  }

  /// 松手提交：震动、下发原生与写库各一次，并等待配置 provider 重建完成。
  Future<void> _commit(double value) async {
    _interacting = false;
    final width = value.round();
    final androidChannel = ref.read(androidChannelProvider.notifier);
    final configDao = ref.configDao;
    await HapticFeedback.mediumImpact();
    await androidChannel.setHistoryFloatHandleWidth(width);
    await configDao.addOrUpdate(.historyFloatHandleWidth, width.toString());
    if (!mounted) {
      return;
    }
    final _ = await ref.refresh(floatWindowSettingsProvider.future);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled;
    return Row(
      children: [
        Expanded(
          child: CSlider(
            min: 5,
            max: 50,
            step: 1,
            value: _previewWidth,
            showStartTick: false,
            showEndTick: false,
            onChanged: enabled
                ? (value) {
                    _interacting = true;
                    setState(() => _previewWidth = value);
                  }
                : null,
            onChangeEnd: enabled ? _commit : null,
          ),
        ),
        SizedBox(
          width: 24,
          child: Text(
            _previewWidth.round().toString(),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}

class _HandleColorPreview extends StatelessWidget {
  final Color color;

  const _HandleColorPreview({
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: const Color(0x29000000),
        ),
      ),
    );
  }
}
