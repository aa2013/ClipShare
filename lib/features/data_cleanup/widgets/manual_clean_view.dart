import 'dart:async';

import 'package:clipshare/core/database/tables/app_info.dart';
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/features/app_selection/source_picker_entry.dart';
import 'package:clipshare/features/data_cleanup/providers/data_cleanup_page_provider.dart';
import 'package:clipshare/features/data_cleanup/widgets/data_cleanup_card.dart';
import 'package:clipshare/features/data_cleanup/widgets/data_cleanup_device_chips.dart';
import 'package:clipshare/features/data_cleanup/widgets/data_cleanup_filter_row.dart';
import 'package:clipshare/features/data_cleanup/widgets/data_cleanup_hint_text.dart';
import 'package:clipshare/features/data_cleanup/widgets/data_cleanup_switch_row.dart';
import 'package:clipshare/features/device/widgets/device_platform_icon.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/base/inline_choice_chips.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 可按内容类型过滤的类型。
const List<HistoryContentType> _contentTypes = [
  .text,
  .image,
  .file,
  .sms,
];

/// 日期过滤模式：日期范围。
const int _rangeModeIndex = 0;

/// 日期过滤模式：保留最近 N 天。
const int _daysModeIndex = 1;

/// 保留天数输入框宽度。
const double _daysInputWidth = 72;

/// 手动清理：按标签/设备/来源/日期/内容类型筛选历史，保存过滤条件或执行清理。
///
/// 过滤条件、保留选项与操作都读写 [DataCleanupPageNotifier]；
/// 任一维度不选即不限，日期范围不随过滤配置保存。
class ManualCleanView extends ConsumerStatefulWidget {
  const ManualCleanView({super.key});

  @override
  ConsumerState<ManualCleanView> createState() => _ManualCleanViewState();
}

class _ManualCleanViewState extends ConsumerState<ManualCleanView> {
  /// 保留天数输入控制器
  late final TextEditingController _saveDaysController;

  @override
  void initState() {
    super.initState();
    final saveDays = ref.read(dataCleanupPageProvider).saveDays;
    _saveDaysController = TextEditingController(
      text: saveDays == 0 ? '' : saveDays.toString(),
    );
  }

  @override
  void dispose() {
    _saveDaysController.dispose();
    super.dispose();
  }

  /// 打开来源（应用）选择弹窗，确认后返回全部选中的 appId。
  Future<List<String>?> _openSourcePicker(
    BuildContext context,
    Set<String> selected,
  ) {
    final appInfos = ref.read(clipboardSourceProvider).requireValue.appInfos;
    final devices = ref.read(dataCleanupPageProvider).allDevices.toList();
    return showSourcePicker(
      context,
      sources: appInfos,
      devices: devices,
      selectedIds: selected,
      deviceIconOf: _deviceIconOf(devices),
    );
  }

  /// 按设备标识取平台图标；设备不在 [devices] 中时不展示图标。
  IconData? Function(String devId) _deviceIconOf(List<Device> devices) {
    final icons = {
      for (final dev in devices)
        dev.guid: resolveDeviceIcon(PlatformType(dev.type)),
    };
    return (devId) => icons[devId];
  }

  /// 保留天数输入变化：清空或非数字按 0 处理。
  void _onSaveDaysChanged(String text) {
    final notifier = ref.read(dataCleanupPageProvider.notifier);
    notifier.updateSaveDays(int.tryParse(text) ?? 0);
  }

  /// 清理前统计命中数量并弹确认框。
  Future<void> _confirmAndClean() async {
    final notifier = ref.read(dataCleanupPageProvider.notifier);
    final cnt = await notifier.countByFilter();
    if (!mounted) {
      return;
    }
    if (cnt == 0) {
      toast.success(context, l10n.noDataFromFilter);
      return;
    }
    final actions = DialogActions(
      cancel: const DialogAction(),
      confirm: DialogAction(
        onPressed: () {
          // 确认按钮在弹窗交互后才触发，需再次校验页面是否仍在
          if (!mounted) {
            return;
          }
          notifier.cleanData(context);
        },
      ),
    );
    final tips = dialogManager.tips(
      context,
      text: l10n.filterCleaningConfirmation(cnt.toString()),
      actions: actions,
    );
    unawaited(tips);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(appLocalizationsProvider);
    final state = ref.watch(dataCleanupPageProvider);
    final notifier = ref.read(dataCleanupPageProvider.notifier);
    final appInfos = ref.watch(clipboardSourceProvider).requireValue.appInfos;
    final sp = context.cSpacings;
    return ListView(
      padding: EdgeInsets.only(bottom: sp.sp4),
      children: [
        DataCleanupCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DataCleanupHintText(l10n.filterTips),
              SizedBox(height: sp.sp3),
              // 日期行须位于卡片顶部：范围选择弹层只在下方空间不足时才向上翻转，
              // 放得靠下会溢出屏幕底部。
              DataCleanupFilterRow(
                label: l10n.filterByDate,
                child: _buildDateFilter(state, notifier),
              ),
              DataCleanupFilterRow(
                label: l10n.filterByTag,
                child: _buildTagChips(state, notifier),
              ),
              DataCleanupFilterRow(
                label: l10n.filterByDevice,
                child: const DataCleanupDeviceChips(),
              ),
              DataCleanupFilterRow(
                label: l10n.filterBySource,
                child: _buildSourceChips(appInfos, state, notifier),
              ),
              DataCleanupFilterRow(
                label: l10n.filterByContentType,
                child: _buildContentTypeChips(state, notifier),
              ),
              DataCleanupSwitchRow(
                title: l10n.saveTopData,
                description: l10n.saveTopDataDesc,
                value: state.saveTopData,
                onChanged: notifier.setSaveTopData,
              ),
              DataCleanupSwitchRow(
                title: l10n.removeLocalFiles,
                description: l10n.removeLocalFilesDesc,
                value: state.removeFiles,
                onChanged: notifier.setRemoveFiles,
              ),
              SizedBox(height: sp.sp2),
              _buildActions(notifier),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTagChips(
    DataCleanupPageState state,
    DataCleanupPageNotifier notifier,
  ) {
    return InlineChoiceChips(
      options: [
        for (final tag in state.allTags)
          CPickerOption(key: tag, label: '#$tag'),
      ],
      selected: state.selectedTags,
      onChanged: notifier.setSelectedTags,
      pickerTitle: l10n.pickTags,
    );
  }

  Widget _buildSourceChips(
    List<AppInfo> appInfos,
    DataCleanupPageState state,
    DataCleanupPageNotifier notifier,
  ) {
    return InlineChoiceChips(
      options: [
        for (final app in appInfos)
          CPickerOption(
            key: app.appId,
            label: app.name,
            icon: Image.memory(
              app.iconBytes,
              width: inlineChoiceIconSize,
              height: inlineChoiceIconSize,
            ),
          ),
      ],
      selected: state.selectedSources,
      onChanged: notifier.setSelectedSources,
      pickerTitle: l10n.pickSource,
      openPicker: _openSourcePicker,
    );
  }

  /// 日期过滤：日期范围与保留最近 N 天两种模式互斥。
  Widget _buildDateFilter(
    DataCleanupPageState state,
    DataCleanupPageNotifier notifier,
  ) {
    final sp = context.cSpacings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CSeg.fromStrings(
          selectedIndex: state.useDaysFilter ? _daysModeIndex : _rangeModeIndex,
          options: [l10n.dateRange, l10n.retainDays],
          onChanged: (index) => notifier.setUseDaysFilter(index == _daysModeIndex),
        ),
        SizedBox(height: sp.sp2),
        if (state.useDaysFilter)
          _buildSaveDaysInput(state)
        else
          CDateRangePicker(
            stretch: context.isCompactScreen,
            value: CDateRange(
              start: DateTime.tryParse(state.startDate ?? ''),
              end: DateTime.tryParse(state.endDate ?? ''),
            ),
            startPlaceholder: l10n.startDate,
            endPlaceholder: l10n.endDate,
            cancelLabel: l10n.dialogCancelText,
            confirmLabel: l10n.confirm,
            onChanged: (range) => notifier.setDateRange(
              start: range.start,
              end: range.end,
            ),
          ),
      ],
    );
  }

  /// 保留最近 N 天：数字输入 + 单位 + 清理范围说明。
  Widget _buildSaveDaysInput(DataCleanupPageState state) {
    final sp = context.cSpacings;
    final saveDays = state.saveDays;
    return Row(
      children: [
        SizedBox(
          width: _daysInputWidth,
          child: CInput(
            controller: _saveDaysController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            autofocus: true,
            onChanged: _onSaveDaysChanged,
          ),
        ),
        SizedBox(width: sp.sp2),
        DataCleanupHintText(l10n.day),
        if (saveDays > 0) ...[
          SizedBox(width: sp.sp2),
          Flexible(
            child: DataCleanupHintText(
              l10n.cleanDataBeforeDaysHint(saveDays.toString()),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildContentTypeChips(
    DataCleanupPageState state,
    DataCleanupPageNotifier notifier,
  ) {
    final sp = context.cSpacings;
    return Wrap(
      spacing: sp.sp1,
      runSpacing: sp.sp1,
      children: [
        for (final type in _contentTypes)
          CChip(
            label: type.label,
            selected: state.selectedContentTypes.contains(type),
            onTap: () => notifier.toggleContentType(type),
          ),
      ],
    );
  }

  /// 卡底动作行：保存配置与开始清理依次靠右；宽度不足时换行，不溢出。
  Widget _buildActions(DataCleanupPageNotifier notifier) {
    final sp = context.cSpacings;
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: sp.sp2,
      runSpacing: sp.sp1,
      children: [
        CButton(
          leading: const Icon(Icons.save_outlined),
          label: l10n.saveFilterConfig,
          tone: .plain,
          onPressed: () => notifier.saveFilterConfig(context),
        ),
        CButton(
          leading: const Icon(Icons.cleaning_services_outlined),
          label: l10n.startClean,
          tone: .danger,
          onPressed: _confirmAndClean,
        ),
      ],
    );
  }
}
