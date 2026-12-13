import 'package:clipshare/core/database/tables/app_info.dart';
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/features/app_selection/source_picker_entry.dart';
import 'package:clipshare/features/device/widgets/device_platform_icon.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/extensions/time_extension.dart';
import 'package:clipshare/shared/models/history/search_filter.dart';
import 'package:clipshare/shared/widgets/base/inline_choice_chips.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 筛选分组标题字号。
const double _sectionLabelFontSize = 12;

/// 面板内的 chip 未选中底：用主题的 [AppColors.panelFill]，比 surface2 亮、比纯白柔和。
Color _chipBackgroundOf(BuildContext context) => context.appColors.panelFill;

/// 历史高级筛选表单：日期 / 同步状态 / 设备 / 标签 / 来源。
///
/// 受控组件：条件变化通过 [onChanged] 上报草稿，由宿主决定何时提交。
/// 设备、标签、来源经 [InlineChoiceChips] 内联展示，其余候选项通过弹窗选择。
class FilterDetail extends StatefulWidget {
  /// 当前筛选条件。
  final SearchFilter value;

  /// 可筛选设备（本机在首位）。
  final List<Device> devices;

  /// 全部标签名。
  final List<String> tags;

  /// 全部来源（应用）信息。
  final List<AppInfo> sources;

  /// 条件变化回调。
  final ValueChanged<SearchFilter> onChanged;

  const FilterDetail({
    super.key,
    required this.value,
    required this.devices,
    required this.tags,
    required this.sources,
    required this.onChanged,
  });

  @override
  State<FilterDetail> createState() => _FilterDetailState();
}

class _FilterDetailState extends State<FilterDetail> {
  /// 按设备标识取展示名，未命中时返回未知。
  String _deviceName(String guid) {
    final device = _deviceByGuid(guid);
    return device?.displayName ?? l10n.unknown;
  }

  Device? _deviceByGuid(String guid) {
    for (final device in widget.devices) {
      if (device.guid == guid) {
        return device;
      }
    }
    return null;
  }

  /// 设备平台图标，未知平台回退到通用设备图标。
  IconData _deviceIcon(Device device) {
    return resolveDeviceIcon(PlatformType(device.type));
  }

  /// 按设备标识取平台图标，未收录的设备不展示图标。
  IconData? _deviceIconOf(String guid) {
    final device = _deviceByGuid(guid);
    return device == null ? null : _deviceIcon(device);
  }

  /// 当前同步状态：三态互斥，由筛选条件反推。
  _SyncFilter get _syncFilter {
    final filter = widget.value;
    if (filter.onlySynced) {
      return .synced;
    }
    if (filter.onlyNoSync) {
      return .unsynced;
    }
    return .all;
  }

  /// 切换同步状态：三态互斥，选择其一即清空另一状态。
  void _setSyncFilter(_SyncFilter sync) {
    final filter = widget.value;
    final next = switch (sync) {
      .all => filter.copyWith(onlyNoSync: false, onlySynced: false),
      .synced => filter.copyWith(onlyNoSync: false, onlySynced: true),
      .unsynced => filter.copyWith(onlyNoSync: true, onlySynced: false),
    };
    widget.onChanged(next);
  }

  void _setDevices(Set<String> devIds) {
    widget.onChanged(widget.value.copyWith(devIds: devIds));
  }

  void _setTags(Set<String> tags) {
    widget.onChanged(widget.value.copyWith(tags: tags));
  }

  void _setApps(Set<String> appIds) {
    widget.onChanged(widget.value.copyWith(appIds: appIds));
  }

  /// 打开来源「更多」弹窗：按设备分组，确认后返回全部选中的 appId。
  Future<List<String>?> _openSourcePicker(BuildContext context, Set<String> selected) {
    return showSourcePicker(
      context,
      sources: widget.sources,
      devices: widget.devices,
      selectedIds: selected,
      deviceIconOf: _deviceIconOf,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildSection(label: l10n.dateRange, child: _buildDateRange()),
        _buildSection(label: l10n.syncStatus, child: _buildSyncChips()),
        _buildSection(label: l10n.device, child: _buildDeviceChips()),
        _buildSection(label: l10n.tags, child: _buildTagChips()),
        _buildSection(label: l10n.source, child: _buildSourceChips()),
      ],
    );
  }

  /// 筛选分组：标题在上、控件在下。
  Widget _buildSection({required String label, required Widget child}) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    return Padding(
      padding: EdgeInsets.only(bottom: sp.sp3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: _sectionLabelFontSize,
              fontWeight: FontWeight.w500,
              color: colors.muted,
            ),
          ),
          SizedBox(height: sp.sp1),
          child,
        ],
      ),
    );
  }

  Widget _buildDateRange() {
    final filter = widget.value;
    return CDateRangePicker(
      // 小屏内联表单整列撑满，弹窗内保持贴合内容宽度。
      stretch: context.isCompactScreen,
      value: CDateRange(
        start: DateTime.tryParse(filter.startDate),
        end: DateTime.tryParse(filter.endDate),
      ),
      startPlaceholder: l10n.startDate,
      endPlaceholder: l10n.endDate,
      cancelLabel: l10n.dialogCancelText,
      confirmLabel: l10n.confirm,
      onChanged: (range) {
        widget.onChanged(
          filter.copyWith(
            startDate: range.start?.format('yyyy-MM-dd') ?? '',
            endDate: range.end?.format('yyyy-MM-dd') ?? '',
          ),
        );
      },
    );
  }

  Widget _buildSyncChips() {
    final current = _syncFilter;
    final chipBackground = _chipBackgroundOf(context);
    final sp = context.cSpacings;
    return Wrap(
      spacing: sp.sp1,
      runSpacing: sp.sp1,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        CChip(
          label: l10n.all,
          backgroundColor: chipBackground,
          selected: current == .all,
          onTap: () => _setSyncFilter(.all),
        ),
        CChip(
          label: l10n.synced,
          backgroundColor: chipBackground,
          selected: current == .synced,
          onTap: () => _setSyncFilter(.synced),
        ),
        CChip(
          label: l10n.unsynced,
          backgroundColor: chipBackground,
          selected: current == .unsynced,
          onTap: () => _setSyncFilter(.unsynced),
        ),
      ],
    );
  }

  Widget _buildDeviceChips() {
    return InlineChoiceChips(
      options: [
        for (final dev in widget.devices)
          CPickerOption(
            key: dev.guid,
            label: _deviceName(dev.guid),
            icon: Icon(_deviceIcon(dev)),
          ),
      ],
      selected: widget.value.devIds,
      onChanged: _setDevices,
      pickerTitle: l10n.pickDevices,
      chipBackground: _chipBackgroundOf(context),
    );
  }

  Widget _buildTagChips() {
    return InlineChoiceChips(
      options: [
        for (final tag in widget.tags)
          CPickerOption(key: tag, label: '#$tag'),
      ],
      selected: widget.value.tags,
      onChanged: _setTags,
      pickerTitle: l10n.pickTags,
      chipBackground: _chipBackgroundOf(context),
      creatable: true,
      createLabelBuilder: (name) => l10n.createNamed(name),
      createdLabelBuilder: _createdTagLabel,
    );
  }

  Widget _buildSourceChips() {
    return InlineChoiceChips(
      options: [
        for (final app in widget.sources)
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
      selected: widget.value.appIds,
      onChanged: _setApps,
      pickerTitle: l10n.pickSource,
      chipBackground: _chipBackgroundOf(context),
      openPicker: _openSourcePicker,
    );
  }
}

/// 新建标签的展示文案：与其他标签 chip 一致带 # 前缀。
String _createdTagLabel(String name) => '#$name';

/// 同步状态三态。
enum _SyncFilter { all, synced, unsynced }
