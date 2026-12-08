import 'package:clipshare/core/database/tables/app_info.dart';
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/features/device/widgets/device_platform_icon.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/extensions/time_extension.dart';
import 'package:clipshare/shared/models/search_filter.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/widgets/base/empty_content.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';

/// 内联 chip 最多展示数量，超出的候选项通过「更多」按钮进入选择弹窗。
const int _maxInlineChips = 5;

/// 选择弹窗使用透明路由遮罩：遮罩与模糊由 CPickerDialog 自身绘制，
/// 避免路由遮罩与其叠加导致画面变暗。
const Color _pickerBarrierColor = Colors.transparent;

/// 筛选分组标题字号。
const double _sectionLabelFontSize = 12;

/// chip 行内图标边长。
const double _chipIconSize = 16;

/// 无候选项时空态图标边长，与旧筛选面板保持一致的紧凑尺寸。
const double _emptyIconSize = 40;

/// 面板内的 chip 未选中底：用主题的 [AppColors.panelFill]，比 surface2 亮、比纯白柔和。
Color _chipBackgroundOf(BuildContext context) => context.appColors.panelFill;

/// 历史高级筛选表单：日期 / 同步状态 / 设备 / 标签 / 来源。
///
/// 受控组件：条件变化通过 [onChanged] 上报草稿，由宿主决定何时提交。
/// 设备、标签、来源最多内联展示 [_maxInlineChips] 个 chip，其余通过弹窗选择；
/// 打开面板与弹窗确定后都把已选中的项排在前面，直接点击 chip 不改变位置。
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
  /// 本次会话新建的标签（不在来源字典中）；取消/关闭面板后随组件销毁。
  final List<String> _createdTags = [];

  /// 选择弹窗确认后的内联展示顺序快照：已选项置前；
  /// 直接点 chip 只切换选中态，不改写快照。
  List<String>? _devOrder;
  List<String>? _tagOrder;
  List<String>? _appOrder;

  @override
  void initState() {
    super.initState();
    _devOrder = _initialOrder(_devCandidates, widget.value.devIds);
    _tagOrder = _initialOrder(_tagCandidates, widget.value.tags);
    _appOrder = _initialOrder(_appCandidates, widget.value.appIds);
  }

  /// 初始展示顺序：已生效的筛选条件置前，避免被截断后看不到。
  List<String> _initialOrder(List<String> candidates, Set<String> selected) {
    return [
      ...candidates.where(selected.contains),
      ...candidates.where((key) => !selected.contains(key)),
    ];
  }

  /// 本机设备标识：设备列表约定本机在首位。
  String? get _selfGuid {
    if (widget.devices.isEmpty) {
      return null;
    }
    return widget.devices.first.guid;
  }

  /// 设备全集，顺序沿用外部传入顺序。
  List<String> get _devCandidates {
    return [for (final dev in widget.devices) dev.guid];
  }

  /// 标签全集：会话内新建的标签置前。
  List<String> get _tagCandidates {
    return <String>{..._createdTags, ...widget.tags}.toList();
  }

  /// 来源全集（appId）。
  List<String> get _appCandidates {
    return [for (final app in widget.sources) app.appId];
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
  IconData _deviceIcon(Device? device) {
    if (device == null) {
      return Icons.devices_other_outlined;
    }
    return devicePlatformIconData[PlatformType(device.type)] ?? Icons.devices_other_outlined;
  }

  /// 按快照顺序重排候选：快照中已不存在的键丢弃，新增候选追加到末尾。
  List<String> _applyOrder(List<String> candidates, List<String>? order) {
    if (order == null) {
      return candidates;
    }
    final existing = candidates.toSet();
    final ordered = [
      for (final key in order)
        if (existing.contains(key)) key,
    ];
    final appended = [
      for (final key in candidates)
        if (!order.contains(key)) key,
    ];
    return [...ordered, ...appended];
  }

  /// 计算内联展示键：按快照顺序取前 [_maxInlineChips] 个。
  List<String> _displayKeys(List<String> candidates, List<String>? order) {
    return _applyOrder(candidates, order).take(_maxInlineChips).toList();
  }

  /// 计算弹窗确认后的展示顺序：当前已选项全部置前，未选项保持其后。
  List<String> _orderOnCommit({
    required List<String> candidates,
    required List<String>? order,
    required List<String> selectedKeys,
  }) {
    final ordered = _applyOrder(candidates, order);
    final selected = selectedKeys.toSet();
    return [
      ...ordered.where(selected.contains),
      ...ordered.where((key) => !selected.contains(key)),
    ];
  }

  void _toggleDev(String guid) {
    final devIds = Set<String>.of(widget.value.devIds);
    if (!devIds.add(guid)) {
      devIds.remove(guid);
    }
    widget.onChanged(widget.value.copyWith(devIds: devIds));
  }

  void _toggleTag(String tag) {
    final tags = Set<String>.of(widget.value.tags);
    if (!tags.add(tag)) {
      tags.remove(tag);
    }
    widget.onChanged(widget.value.copyWith(tags: tags));
  }

  void _toggleApp(String appId) {
    final appIds = Set<String>.of(widget.value.appIds);
    if (!appIds.add(appId)) {
      appIds.remove(appId);
    }
    widget.onChanged(widget.value.copyWith(appIds: appIds));
  }

  /// 切换同步状态：三态互斥，选择其一即清空另一状态。
  void _setSyncFilter(_SyncFilter sync) {
    final filter = switch (sync) {
      .all => widget.value.copyWith(onlyNoSync: false, onlySynced: false),
      .synced => widget.value.copyWith(onlyNoSync: false, onlySynced: true),
      .unsynced => widget.value.copyWith(onlyNoSync: true, onlySynced: false),
    };
    widget.onChanged(filter);
  }

  /// 打开通用选择弹窗并等待确定结果；取消或关闭返回 null。
  Future<List<String>?> _showPicker(
    BuildContext context, {
    required String title,
    List<CPickerOption> options = const [],
    List<CPickerGroup> groups = const [],
    required List<String> selected,
    bool creatable = false,
  }) async {
    List<String>? result;
    late final DialogController controller;
    controller = dialogManager.open(
      context,
      CPickerDialog(
        open: true,
        title: title,
        options: options,
        groups: groups,
        selected: selected,
        creatable: creatable,
        searchHint: l10n.search,
        emptyText: l10n.noMatch,
        cancelText: l10n.dialogCancelText,
        confirmText: l10n.confirm,
        createLabelBuilder: (name) => l10n.createNamed(name),
        // 仅记录结果，由 onClose 统一关闭，避免确认期间提前弹栈。
        onCommit: (keys) {
          result = keys;
          return true;
        },
        onClose: () => controller.close(),
      ),
      barrierColor: _pickerBarrierColor,
    );
    await controller.future;
    return result;
  }

  /// 设备选择：平铺多选，平台图标区分设备。
  Future<void> _openDevicePicker() async {
    final options = [
      for (final dev in widget.devices)
        CPickerOption(
          key: dev.guid,
          label: dev.displayName,
          icon: Icon(_deviceIcon(dev)),
        ),
    ];
    final result = await _showPicker(
      context,
      title: l10n.pickDevices,
      options: options,
      selected: widget.value.devIds.toList(),
    );
    if (result == null || !mounted) {
      return;
    }
    setState(() {
      _devOrder = _orderOnCommit(
        candidates: _devCandidates,
        order: _devOrder,
        selectedKeys: result,
      );
    });
    widget.onChanged(widget.value.copyWith(devIds: result.toSet()));
  }

  /// 标签选择：平铺多选，支持搜索创建；新建标签登记到会话候选集。
  Future<void> _openTagPicker() async {
    final options = [
      for (final tag in _tagCandidates)
        CPickerOption(
          key: tag,
          label: '#$tag',
        ),
    ];
    final result = await _showPicker(
      context,
      title: l10n.pickTags,
      options: options,
      selected: widget.value.tags.toList(),
      creatable: true,
    );
    if (result == null) {
      return;
    }
    _registerCreatedTags(result);
    if (!mounted) {
      return;
    }
    setState(() {
      _tagOrder = _orderOnCommit(
        candidates: _tagCandidates,
        order: _tagOrder,
        selectedKeys: result,
      );
    });
    widget.onChanged(widget.value.copyWith(tags: result.toSet()));
  }

  /// 把弹窗内新建的标签登记为会话候选，避免 chip 行看不到新建项。
  void _registerCreatedTags(List<String> keys) {
    final known = <String>{...widget.tags, ..._createdTags};
    final unknown = keys.where((key) => !known.contains(key));
    if (unknown.isEmpty) {
      return;
    }
    _createdTags.insertAll(0, unknown);
  }

  /// 来源选择：按设备分组折叠展示，选中项回写 appId 集合。
  Future<void> _openSourcePicker() async {
    final result = await _showPicker(
      context,
      title: l10n.pickSource,
      groups: _buildSourceGroups(),
      selected: widget.value.appIds.toList(),
    );
    if (result == null || !mounted) {
      return;
    }
    setState(() {
      _appOrder = _orderOnCommit(
        candidates: _appCandidates,
        order: _appOrder,
        selectedKeys: result,
      );
    });
    widget.onChanged(widget.value.copyWith(appIds: result.toSet()));
  }

  /// 来源分组标题：本机组优先用设备名（自定义名或机器名），其余沿用展示名。
  String _sourceGroupTitle(String guid) {
    final device = _deviceByGuid(guid);
    if (device == null) {
      return l10n.unknown;
    }
    if (guid == _selfGuid && device.name.isNotEmpty) {
      return device.name;
    }
    return device.displayName;
  }

  /// 按设备聚合来源；分组顺序跟随设备列表（本机在前），未知设备排在末尾。
  List<CPickerGroup> _buildSourceGroups() {
    final appsByDev = <String, List<AppInfo>>{};
    for (final app in widget.sources) {
      appsByDev.putIfAbsent(app.devId, () => []).add(app);
    }
    final deviceOrder = [for (final dev in widget.devices) dev.guid];
    final grouped = [
      ...deviceOrder.where(appsByDev.containsKey),
      ...appsByDev.keys.where((guid) => !deviceOrder.contains(guid)),
    ];
    return [
      for (final guid in grouped)
        CPickerGroup(
          key: guid,
          title: _sourceGroupTitle(guid),
          icon: Icon(_deviceIcon(_deviceByGuid(guid))),
          options: [
            for (final app in appsByDev[guid]!)
              CPickerOption(
                key: app.appId,
                label: app.name,
                sub: app.appId.isEmpty ? null : app.appId,
                icon: Image.memory(
                  app.iconBytes,
                  width: _chipIconSize,
                  height: _chipIconSize,
                ),
              ),
          ],
        ),
    ];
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
    return _buildChipWrap([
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
    ]);
  }

  Widget _buildDeviceChips() {
    final candidates = _devCandidates;
    final displayKeys = _displayKeys(candidates, _devOrder);
    final selected = widget.value.devIds;
    final chipBackground = _chipBackgroundOf(context);
    return _buildChipWrap([
      for (final guid in displayKeys)
        CChip(
          label: _deviceName(guid),
          leading: Icon(_deviceIcon(_deviceByGuid(guid))),
          backgroundColor: chipBackground,
          selected: selected.contains(guid),
          onTap: () => _toggleDev(guid),
        ),
      if (candidates.length > _maxInlineChips) _buildMoreChip(onTap: _openDevicePicker),
    ]);
  }

  Widget _buildTagChips() {
    final candidates = _tagCandidates;
    final displayKeys = _displayKeys(candidates, _tagOrder);
    final selected = widget.value.tags;
    final chipBackground = _chipBackgroundOf(context);
    return _buildChipWrap([
      for (final tag in displayKeys)
        CChip(
          label: '#$tag',
          backgroundColor: chipBackground,
          selected: selected.contains(tag),
          onTap: () => _toggleTag(tag),
        ),
      if (candidates.length > _maxInlineChips) _buildMoreChip(onTap: _openTagPicker),
    ]);
  }

  Widget _buildSourceChips() {
    final candidates = _appCandidates;
    final displayKeys = _displayKeys(candidates, _appOrder);
    final selected = widget.value.appIds;
    final appsByKey = {for (final app in widget.sources) app.appId: app};
    return _buildChipWrap([
      for (final appId in displayKeys)
        _SourceChip(
          app: appsByKey[appId],
          selected: selected.contains(appId),
          onTap: () => _toggleApp(appId),
        ),
      if (candidates.length > _maxInlineChips) _buildMoreChip(onTap: _openSourcePicker),
    ]);
  }

  /// chip 行：无候选项时展示紧凑空态，避免分组只剩标题。
  Widget _buildChipWrap(List<Widget> children) {
    if (children.isEmpty) {
      return const EmptyContent(size: _emptyIconSize);
    }
    final sp = context.cSpacings;
    return Wrap(
      spacing: sp.sp1,
      runSpacing: sp.sp1,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: children,
    );
  }

  /// 「更多」入口：打开弹窗选择未内联展示的候选项。
  Widget _buildMoreChip({required VoidCallback onTap}) {
    return CChip(
      label: l10n.more,
      leading: const Icon(Icons.add),
      backgroundColor: _chipBackgroundOf(context),
      onTap: onTap,
    );
  }
}

/// 同步状态三态。
enum _SyncFilter { all, synced, unsynced }

/// 来源 chip：应用图标 + 名称，点选切换选中状态。
class _SourceChip extends StatelessWidget {
  final AppInfo? app;
  final bool selected;
  final VoidCallback onTap;

  const _SourceChip({
    required this.app,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final app = this.app;
    if (app == null) {
      return const SizedBox.shrink();
    }
    return CChip(
      label: app.name,
      leading: Image.memory(
        app.iconBytes,
        width: _chipIconSize,
        height: _chipIconSize,
      ),
      backgroundColor: _chipBackgroundOf(context),
      selected: selected,
      onTap: onTap,
    );
  }
}
