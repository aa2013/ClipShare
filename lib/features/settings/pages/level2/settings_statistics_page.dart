import 'dart:math';
import 'dart:ui';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/models/chart/bar_chart_item.dart';
import 'package:clipshare/shared/models/chart/pie_data_item.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/widgets/dot.dart';
import 'package:clipshare/shared/widgets/loading/loading.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphic/graphic.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

const _tag = 'SettingsStatisticsPage';

/// 柱状图鼠标悬浮的横向命中半径（画布像素），略大于默认柱宽的一半。
const _barHoverTestRadius = 10.0;

/// 月份选择器的月份标签，随应用语言本地化。
List<String> _localizedMonthLabels(BuildContext context) {
  final locale = Localizations.localeOf(context).toString();
  return [
    for (var month = 1; month <= 12; month++)
      DateFormat.MMM(locale).format(DateTime(2026, month)),
  ];
}

/// 统计图里内容类型原始值到当前语言展示文案的转换。
String _contentTypeLabel(String name) => HistoryContentType.parse(name).label;

/// 统计页，展示历史记录的类型、标签、设备分布与同步比例。
class SettingsStatisticsPage extends ConsumerStatefulWidget {
  final bool embedded;

  const SettingsStatisticsPage({
    super.key,
    this.embedded = false,
  });

  @override
  ConsumerState<SettingsStatisticsPage> createState() => _SettingsStatisticsPageState();
}

class _SettingsStatisticsPageState extends ConsumerState<SettingsStatisticsPage> {

  late CMonthValue _startMonth;
  late CMonthValue _endMonth;

  final List<BarChartItem> _historyTypeCntItems = [];
  final List<BarChartItem> _historyTagCntItems = [];
  final List<PieDataItem> _syncRatePieItems = [];
  final List<BarChartItem> _historyCntForDeviceItems = [];

  /// 首次加载是否已完成，用于区分加载态与空状态。
  bool _loaded = false;

  /// 是否正在刷新，用于刷新按钮的进度反馈。
  bool _refreshing = false;

  /// 递增标记，丢弃过期刷新结果，避免月份切换后旧数据覆盖新数据。
  int _refreshToken = 0;

  /// 数据库实例。
  Future<AppDatabase> get _db => ref.read(appDbProvider.future);

  /// 本机设备信息，用于识别设备维度的自身统计。
  Future<LocalDeviceInfo> get _localDevice => ref.read(localDeviceInfoProvider.future);

  bool get _isAllEmpty =>
      _historyTypeCntItems.isEmpty &&
      _historyTagCntItems.isEmpty &&
      _syncRatePieItems.isEmpty &&
      _historyCntForDeviceItems.isEmpty;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startMonth = CMonthValue(now.year, now.month);
    _endMonth = _startMonth;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshData();
    });
  }

  /// 重新加载全部统计数据。
  ///
  /// 统一在加载完成后一次性更新状态，避免多个统计维度分步刷新造成闪烁。
  Future<void> _refreshData() async {
    final token = ++_refreshToken;
    if (!mounted) {
      return;
    }
    setState(() => _refreshing = true);
    try {
      final db = await _db;
      final localDevice = await _localDevice;
      final typeItems = await _loadHistoryTypeCnt(db);
      final tagItems = await _loadHistoryTagCnt(db);
      final deviceStats = await _loadHistoryCntForDevice(db, localDevice);
      if (!mounted || token != _refreshToken) {
        return;
      }
      setState(() {
        _historyTypeCntItems
          ..clear()
          ..addAll(typeItems);
        _historyTagCntItems
          ..clear()
          ..addAll(tagItems);
        _historyCntForDeviceItems
          ..clear()
          ..addAll(deviceStats.items);
        _syncRatePieItems
          ..clear()
          ..addAll(deviceStats.pieItems);
        _loaded = true;
        _refreshing = false;
      });
    } catch (err, stack) {
      logger.error(_tag, err, stack);
      if (!mounted || token != _refreshToken) {
        return;
      }
      setState(() {
        _loaded = true;
        _refreshing = false;
      });
    }
  }

  /// 应用月份范围筛选并重新拉取统计。
  void _onMonthRangeChanged(CMonthRange range) {
    final start = range.start;
    final end = range.end;
    if (start == null || end == null) {
      return;
    }
    setState(() {
      _startMonth = start;
      _endMonth = end;
    });
    _refreshData();
  }

  /// 不同类型的历史记录数量。
  Future<List<BarChartItem>> _loadHistoryTypeCnt(AppDatabase db) async {
    final typeCntList = await db.historyDao.getHistoryTypeCnt(
      _startMonth.format(),
      _endMonth.format(),
    );
    final items = typeCntList
        .map((e) => BarChartItem(name: e.type, index: e.date, value: e.cnt))
        .toList();
    _padBarItems(items, _contentTypeNameCompare);
    return items;
  }

  /// 各个标签的历史记录引用数量。
  Future<List<BarChartItem>> _loadHistoryTagCnt(AppDatabase db) async {
    final res = await db.historyTagDao.getHistoryTagCnt(
      _startMonth.format(),
      _endMonth.format(),
    );
    return res
        .map((e) => BarChartItem(name: e.tagName, index: e.tagName, value: e.cnt))
        .toList();
  }

  /// 各设备的历史记录数量，并计算本机与同步记录占比。
  Future<({List<BarChartItem> items, List<PieDataItem> pieItems})> _loadHistoryCntForDevice(
    AppDatabase db,
    LocalDeviceInfo localDevice,
  ) async {
    final res = await db.historyDao.getHistoryCntForDevice(
      _startMonth.format(),
      _endMonth.format(),
      localDevice,
    );
    final items = res
        .map((e) => BarChartItem(name: e.devName, index: e.month, value: e.cnt))
        .toList();
    _padBarItems(items);

    final selfId = localDevice.baseDeviceInfo.guid;
    var sync = 0;
    var self = 0;
    for (final item in res) {
      if (item.devId == selfId) {
        self += item.cnt;
      } else {
        sync += item.cnt;
      }
    }
    final pieItems = res.isEmpty
        ? <PieDataItem>[]
        : [
            PieDataItem(l10n.pieDataStatisticsLocalItemLabel, self),
            PieDataItem(l10n.pieDataStatisticsSyncItemLabel, sync),
          ];
    return (items: items, pieItems: pieItems);
  }

  /// 补齐各月份缺失的类别，使柱状图分组数据完整。
  ///
  /// [nameCompare] 用于同一月份内多个类别的排序，未提供时按名称排序。
  void _padBarItems(
    List<BarChartItem> items, [
    int Function(String a, String b)? nameCompare,
  ]) {
    final groupIndexes = <String, Set<String>>{};
    final allNames = <String>{};
    for (final item in items) {
      allNames.add(item.name);
      groupIndexes.putIfAbsent(item.index, () => <String>{}).add(item.name);
    }
    for (final month in groupIndexes.keys) {
      final diff = allNames.difference(groupIndexes[month]!);
      for (final name in diff) {
        items.add(BarChartItem(name: name, index: month, value: 0));
      }
    }
    items.sort((a, b) {
      final compareIndex = a.index.compareTo(b.index);
      if (compareIndex != 0) {
        return compareIndex;
      }
      if (nameCompare != null) {
        return nameCompare(a.name, b.name);
      }
      return a.name.compareTo(b.name);
    });
  }

  /// 按内容类型的展示顺序比较名称。
  int _contentTypeNameCompare(String a, String b) {
    return HistoryContentType.parse(a).order.compareTo(HistoryContentType.parse(b).order);
  }

  @override
  Widget build(BuildContext context) {
    final content = _buildContent(context);
    // 小屏页面骨架由 SettingsSectionContentPage 统一提供。
    if (context.isCompactScreen) {
      return content;
    }
    // 宽屏嵌入设置弹窗时不铺页面底色，仅保留外边距，与其它设置分区一致透出面板。
    return Padding(
      padding: const EdgeInsets.all(8),
      child: content,
    );
  }

  Widget _buildContent(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refreshData,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: <Widget>[
              Text(l10n.statisticsPageFilterRangeText),
              const SizedBox(width: 10),
              CMonthRangePicker(
                value: CMonthRange(start: _startMonth, end: _endMonth),
                startPlaceholder: l10n.startDate,
                endPlaceholder: l10n.endDate,
                cancelLabel: l10n.dialogCancelText,
                confirmLabel: l10n.dialogConfirmText,
                clearable: false,
                monthLabels: _localizedMonthLabels(context),
                onChanged: _onMonthRangeChanged,
              ),
              if (_refreshing)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Loading(width: 20),
                )
              else
                CIconButton(
                  tooltip: l10n.refresh,
                  onPressed: _refreshData,
                  icon: const Icon(Icons.refresh),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: !_loaded
                ? const Center(child: Loading())
                : Row(
                    children: [
                      Expanded(child: Container()),
                      Container(
                        constraints: const BoxConstraints(maxWidth: 400),
                        child: _isAllEmpty
                            ? CEmpty(text: l10n.emptyData)
                            : GridView.count(
                                crossAxisCount: 1,
                                children: [
                                  if (_historyTypeCntItems.isNotEmpty)
                                    _BarChart(
                                      data: _historyTypeCntItems,
                                      title: l10n.statisticsPageHistoryTypeCntTitle,
                                      nameLabel: _contentTypeLabel,
                                    ),
                                  if (_syncRatePieItems.isNotEmpty)
                                    _PieChart(
                                      data: _syncRatePieItems,
                                      title: l10n.statisticsPageSyncRatePie,
                                    ),
                                  if (_historyCntForDeviceItems.isNotEmpty)
                                    _BarChart(
                                      data: _historyCntForDeviceItems,
                                      title: l10n.statisticsPageHistoryCntForDevice,
                                    ),
                                  if (_historyTagCntItems.isNotEmpty)
                                    _BarChart(
                                      data: _historyTagCntItems,
                                      title: l10n.statisticsPageHistoryTagCnt,
                                    ),
                                ],
                              ),
                      ),
                      Expanded(child: Container()),
                    ],
                  ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

/// 图表标题与图例。
class _Indicators extends StatelessWidget {
  final List<String> names;
  final String title;

  const _Indicators({
    required this.names,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.only(left: 10, right: 10),
          child: Align(
            alignment: Alignment.center,
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              names.length,
              (index) {
                return Container(
                  margin: names.length != 1 && names.length - 1 != index
                      ? const EdgeInsets.only(right: 10)
                      : null,
                  child: _Indicator(
                    name: names[index],
                    color: Defaults.colors10[index % Defaults.colors10.length],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// 图例中的单项标识：颜色圆点与名称。
class _Indicator extends StatelessWidget {
  final String name;
  final Color color;

  const _Indicator({
    required this.name,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Dot(radius: 5, color: color),
        const SizedBox(width: 5),
        Text(name),
      ],
    );
  }
}

/// 分组的堆叠柱状图，展示按月聚合的统计数据。
class _BarChart extends StatelessWidget {
  final List<BarChartItem> data;
  final String title;

  /// 数据名称到展示文案的转换；为空时直接展示原始名称。
  final String Function(String name)? nameLabel;

  const _BarChart({
    required this.data,
    required this.title,
    this.nameLabel,
  });

  @override
  Widget build(BuildContext context) {
    final List<String> indexNames = [];
    for (final item in data) {
      if (indexNames.contains(item.name)) {
        continue;
      }
      indexNames.add(item.name);
    }
    final nameLabel = this.nameLabel;
    final displayNames = indexNames
        .map((name) => nameLabel?.call(name) ?? name)
        .toList();
    final colors = context.appColors;
    final tooltipTextStyle = TextStyle(
      fontFamily: context.textTheme.bodySmall?.fontFamily,
      fontSize: CTextTheme.fs100,
      color: colors.ink,
    );
    return Container(
      margin: const EdgeInsets.only(top: 10),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(bottom: 5),
            child: _Indicators(
              names: displayNames,
              title: title,
            ),
          ),
          Expanded(
            child: Chart(
              data: data,
              variables: {
                'index': Variable(
                  accessor: (BarChartItem item) => item.index,
                ),
                'name': Variable(
                  accessor: (BarChartItem item) => item.name,
                ),
                'value': Variable(
                  accessor: (BarChartItem item) => item.value,
                ),
              },
              marks: [
                IntervalMark(
                  position: Varset('index') * Varset('value') / Varset('name'),
                  shape: ShapeEncode(value: RectShape(labelPosition: 0.5)),
                  color: ColorEncode(variable: 'name', values: Defaults.colors10),
                  label: LabelEncode(
                    encoder: (tuple) => Label(
                      tuple['value'].toString(),
                      LabelStyle(
                        textStyle: const TextStyle(fontSize: 6),
                      ),
                    ),
                  ),
                  modifiers: [StackModifier()],
                ),
              ],
              coord: RectCoord(
                horizontalRangeUpdater: Defaults.horizontalRangeEvent,
              ),
              axes: [
                Defaults.horizontalAxis,
                Defaults.verticalAxis,
              ],
              selections: {
                'tooltipMouse': PointSelection(
                  on: {
                    GestureType.hover,
                  },
                  // 鼠标移出图表时清除选中，提示与准星随之隐藏。
                  clear: {
                    GestureType.mouseExit,
                  },
                  // 只按横向判断命中：graphic 的悬浮距离是到柱段顶端点的距离，
                  // 不限维度时在柱体中部悬停也会被判为很远，无法命中。
                  nearest: false,
                  dim: Dim.x,
                  testRadius: _barHoverTestRadius,
                  devices: {
                    PointerDeviceKind.mouse,
                  },
                  variable: 'index',
                ),
                'tooltipTouch': PointSelection(
                  on: {
                    GestureType.scaleUpdate,
                    GestureType.tapDown,
                    GestureType.longPressMoveUpdate,
                  },
                  devices: {
                    PointerDeviceKind.touch,
                  },
                  variable: 'index',
                ),
              },
              tooltip: TooltipGuide(
                selections: {'tooltipTouch', 'tooltipMouse'},
                followPointer: [true, true],
                renderer: (size, anchor, selected) {
                  return _simpleTooltip(
                    'index',
                    'name',
                    'value',
                    anchor,
                    selected,
                    nameLabel: nameLabel,
                    backgroundColor: colors.surface,
                    textStyle: tooltipTextStyle,
                  );
                },
              ),
              crosshair: CrosshairGuide(
                selections: {'tooltipTouch', 'tooltipMouse'},
                followPointer: [false, true],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 饼图，展示本机与同步记录的比例。
class _PieChart extends StatelessWidget {
  final List<PieDataItem> data;
  final String title;

  const _PieChart({
    required this.data,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    final List<String> names = [];
    for (final item in data) {
      if (names.contains(item.name)) {
        continue;
      }
      names.add(item.name);
    }
    return Container(
      margin: const EdgeInsets.only(top: 10),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(bottom: 5),
            child: _Indicators(
              names: names,
              title: title,
            ),
          ),
          Expanded(
            child: Chart(
              data: data,
              variables: {
                'name': Variable(
                  accessor: (PieDataItem item) => item.name,
                ),
                'value': Variable(
                  accessor: (PieDataItem item) => item.value,
                ),
              },
              transforms: [
                Proportion(
                  variable: 'value',
                  as: 'percent',
                ),
              ],
              marks: [
                IntervalMark(
                  position: Varset('percent') / Varset('name'),
                  label: LabelEncode(
                    encoder: (tuple) => Label(
                      tuple['value'].toString(),
                      LabelStyle(textStyle: Defaults.runeStyle),
                    ),
                  ),
                  color: ColorEncode(variable: 'name', values: Defaults.colors10),
                  modifiers: [StackModifier()],
                ),
              ],
              coord: PolarCoord(transposed: true, dimCount: 1),
            ),
          ),
        ],
      ),
    );
  }
}

/// 柱状图悬浮提示渲染，列出当前分组内的名称与数值。
///
/// [nameLabel] 用于把数据名称转成展示文案，未提供时直接展示原始名称；
/// 提示框由图表画布直接绘制，无法继承主题，背景与文字样式需由调用方传入。
List<MarkElement> _simpleTooltip(
  String? titleKey,
  String labelKey,
  String valueKey,
  Offset anchor,
  Map<int, Tuple> selectedTuples, {
  String Function(String name)? nameLabel,
  required Color backgroundColor,
  required TextStyle textStyle,
}) {
  final elements = <MarkElement>[];
  const elevation = 4.0;
  final selectedTupleList = selectedTuples.values;
  double maxWidth = 0.0;
  double maxHeight = 0.0;
  final temp = <MarkElement>[];
  String? title;
  var i = 0;
  for (final data in selectedTupleList) {
    if (titleKey != null && title == null) {
      title = data[titleKey].toString();
      final painter = TextPainter(
        text: TextSpan(text: title, style: textStyle),
        textDirection: TextDirection.ltr,
      );
      painter.layout();

      final paintPoint = anchor + const Offset(-4, -2.5);
      maxWidth = max(maxWidth, painter.width);
      maxHeight += painter.height;
      temp.add(
        LabelElement(
          text: title,
          anchor: paintPoint,
          style: LabelStyle(textStyle: textStyle, align: Alignment.centerRight),
        ),
      );
    }
    final dynamic rawLabel = data[labelKey];
    final dynamic label = nameLabel?.call(rawLabel.toString()) ?? rawLabel;
    final dynamic value = data[valueKey];
    const radius = 5.0;
    temp.add(
      CircleElement(
        center: anchor + Offset(0, maxHeight),
        radius: radius,
        style: PaintStyle(
          fillColor: Defaults.colors10[i % 10],
        ),
      ),
    );
    i++;
    final text = '$label: $value';
    final painter = TextPainter(
      text: TextSpan(text: text, style: textStyle),
      textDirection: TextDirection.ltr,
    );
    painter.layout();

    final paintPoint = anchor + Offset(radius * 2, maxHeight + radius * 1.5);
    maxWidth = max(maxWidth, painter.width + radius * 3);
    maxHeight += painter.height;
    temp.add(
      LabelElement(
        text: text,
        anchor: paintPoint,
        style: LabelStyle(
          textStyle: textStyle,
          align: Alignment.topRight,
        ),
      ),
    );
  }
  const padding = 10.0;
  final window = Rect.fromLTWH(
    anchor.dx - padding * 1.5,
    anchor.dy - padding * 1.5,
    maxWidth + padding * 2,
    maxHeight + padding * 2,
  );

  elements.add(
    RectElement(
      borderRadius: BorderRadius.circular(4),
      rect: window,
      style: PaintStyle(fillColor: backgroundColor, elevation: elevation),
    ),
  );
  elements.addAll(temp);
  return elements;
}
