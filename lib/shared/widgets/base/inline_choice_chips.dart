import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// chip 内图标边长，与 chip 行的图标规格保持一致。
const double inlineChoiceIconSize = 16;

/// 选择弹窗使用透明路由遮罩：遮罩与模糊由 CPickerDialog 自身绘制，
/// 避免路由遮罩与其叠加导致画面变暗。
const Color _pickerBarrierColor = Colors.transparent;

/// 内联多选 chip 组：最多内联展示 [maxInline] 个候选项，其余经「更多」弹窗选择。
///
/// 受控组件：选中集合由宿主持有，点选 chip 与弹窗确认都通过 [onChanged] 整体回写。
/// 打开与弹窗确定后把已选项排到前面；直接点 chip 只切换选中态，不改变位置。
/// 候选项延后到达时，其中已选中的同样排到前面。
class InlineChoiceChips extends StatefulWidget {
  /// 内联展示的候选项数量上限的默认值。
  static const int defaultMaxInline = 5;

  /// 全部候选项。
  final List<CPickerOption> options;

  /// 已选中的候选键。
  final Set<String> selected;

  /// 选中集合变化回调，参数为变化后的完整集合。
  final ValueChanged<Set<String>> onChanged;

  /// 「更多」弹窗标题。
  final String pickerTitle;

  /// 内联展示的候选项数量上限；候选项总数超出时才出现「更多」入口。
  final int maxInline;

  /// chip 未选中底色；为空时取 [CChip] 默认底。
  final Color? chipBackground;

  /// 自定义「更多」弹窗，返回确认后的全部选中键，取消或关闭返回 null；
  /// 为空时使用平铺多选的 [CPickerDialog]。
  final Future<List<String>?> Function(
    BuildContext context,
    Set<String> selected,
  )? openPicker;

  /// 默认弹窗内是否允许新建选项；新建项只在本次会话内作为候选。
  final bool creatable;

  /// 默认弹窗内新建行的文案生成器。
  final String Function(String name)? createLabelBuilder;

  /// 新建选项的展示文案生成器；为空时直接使用名称。
  final String Function(String name)? createdLabelBuilder;

  const InlineChoiceChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    required this.pickerTitle,
    this.maxInline = defaultMaxInline,
    this.chipBackground,
    this.openPicker,
    this.creatable = false,
    this.createLabelBuilder,
    this.createdLabelBuilder,
  });

  @override
  State<InlineChoiceChips> createState() => _InlineChoiceChipsState();
}

class _InlineChoiceChipsState extends State<InlineChoiceChips> {
  /// 本次会话在弹窗内新建的选项，不在宿主给出的候选项中；随组件销毁。
  final List<CPickerOption> _created = [];

  /// 展示顺序快照：打开与弹窗确认后已选项置前；直接点 chip 不改写快照。
  late List<String> _order = _initialOrder;

  /// 全部候选：会话内新建的在前，其后沿用宿主给出的顺序。
  List<CPickerOption> get _allOptions {
    return [..._created, ...widget.options];
  }

  /// 全部候选键，顺序与候选一致。
  List<String> get _candidateKeys {
    return [for (final option in _allOptions) option.key];
  }

  /// 初始展示顺序：已生效的选中项置前，避免被截断后看不到。
  List<String> get _initialOrder {
    final selected = widget.selected;
    final keys = _candidateKeys;
    return [
      ...keys.where(selected.contains),
      ...keys.where((key) => !selected.contains(key)),
    ];
  }

  /// 按快照重排候选：快照中已不存在的键丢弃；快照之后才出现的候选，
  /// 已选中的排到最前以免被截断，其余追加到末尾。
  List<String> _applyOrder(List<String> candidates) {
    final known = _order.toSet();
    final present = candidates.toSet();
    final selected = widget.selected;
    final fresh = candidates.where((key) => !known.contains(key));
    return [
      ...fresh.where(selected.contains),
      ..._order.where(present.contains),
      ...fresh.where((key) => !selected.contains(key)),
    ];
  }

  /// 当前内联展示的键：按快照顺序取前 [InlineChoiceChips.maxInline] 个。
  List<String> get _displayKeys {
    return _applyOrder(_candidateKeys).take(widget.maxInline).toList();
  }

  /// 弹窗确认后的展示顺序：当前已选项全部置前，未选项保持其后。
  List<String> _orderOnCommit(List<String> selectedKeys) {
    final selected = selectedKeys.toSet();
    final ordered = _applyOrder(_candidateKeys);
    return [
      ...ordered.where(selected.contains),
      ...ordered.where((key) => !selected.contains(key)),
    ];
  }

  /// 打开平铺多选弹窗并等待确定结果；取消或关闭返回 null。
  Future<List<String>?> _openDefaultPicker(Set<String> selected) async {
    List<String>? result;
    late final DialogController controller;
    controller = dialogManager.open(
      context,
      CPickerDialog(
        open: true,
        title: widget.pickerTitle,
        options: _allOptions,
        selected: selected.toList(),
        creatable: widget.creatable,
        searchHint: l10n.search,
        emptyText: l10n.noMatch,
        cancelText: l10n.dialogCancelText,
        confirmText: l10n.confirm,
        createLabelBuilder: widget.createLabelBuilder,
        createdLabelBuilder: widget.createdLabelBuilder,
        // 仅记录结果，由 onClose 统一关闭，避免确认期间提前弹栈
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

  /// 打开「更多」弹窗，确认后置前已选项并回写选中集合。
  Future<void> _pickMore() async {
    // 自定义弹窗缺省时用平铺弹窗；逐个显式调用，避免 `??` 合并出未绑定的方法 tear-off。
    final customPicker = widget.openPicker;
    final result = customPicker == null
        ? await _openDefaultPicker(widget.selected)
        : await customPicker(context, widget.selected);
    if (result == null || !mounted) {
      return;
    }
    _registerCreated(result);
    setState(() {
      _order = _orderOnCommit(result);
    });
    widget.onChanged(result.toSet());
  }

  /// 把弹窗内新建的选项登记为会话候选，避免 chip 行看不到新建项。
  void _registerCreated(List<String> keys) {
    if (!widget.creatable) {
      return;
    }
    final known = _candidateKeys.toSet();
    final unknown = keys.where((key) => !known.contains(key));
    if (unknown.isEmpty) {
      return;
    }
    final labelOf = widget.createdLabelBuilder;
    _created.insertAll(0, [
      for (final key in unknown)
        CPickerOption(key: key, label: labelOf?.call(key) ?? key),
    ]);
  }

  /// 切换单个键的选中态并回写完整集合。
  void _toggle(String key) {
    final selected = Set<String>.of(widget.selected);
    if (!selected.add(key)) {
      selected.remove(key);
    }
    widget.onChanged(selected);
  }

  @override
  Widget build(BuildContext context) {
    final displayKeys = _displayKeys;
    if (displayKeys.isEmpty) {
      return CEmpty(
        text: l10n.emptyData,
        padding: EdgeInsets.symmetric(vertical: context.cSpacings.sp2),
      );
    }
    final sp = context.cSpacings;
    final optionsByKey = {for (final option in _allOptions) option.key: option};
    return Wrap(
      spacing: sp.sp1,
      runSpacing: sp.sp1,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final key in _displayKeys) _buildChip(optionsByKey[key]!),
        if (_candidateKeys.length > widget.maxInline)
          CChip(
            label: l10n.more,
            leading: const Icon(Icons.add),
            backgroundColor: widget.chipBackground,
            onTap: _pickMore,
          ),
      ],
    );
  }

  /// 候选项 chip：点选切换选中态。
  Widget _buildChip(CPickerOption option) {
    return CChip(
      label: option.label,
      leading: option.icon,
      backgroundColor: widget.chipBackground,
      selected: widget.selected.contains(option.key),
      onTap: () => _toggle(option.key),
    );
  }
}
