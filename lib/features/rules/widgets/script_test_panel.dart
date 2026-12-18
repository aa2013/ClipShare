import 'dart:math';

import 'package:clipshare/features/rules/enums/script_test_panel_tab.dart';
import 'package:clipshare/features/rules/widgets/rule_result_highlight.dart';
import 'package:clipshare/features/rules/widgets/script_compile_info_highlight.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/list_extension.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/models/rule/rule_exec_result.dart';
import 'package:clipshare/shared/widgets/dot.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'rule_log_line_highlight.dart';

typedef WidgetBuilder = Widget Function(BuildContext context);

class ScriptTestPanel extends StatefulWidget {
  final bool showUnfoldButton;
  final TextEditingController? paramsController;

  /// 参数面板的页签标题；为空时使用默认参数文案。
  final String? paramsTitle;

  /// 参数输入框占位提示；为空时使用默认请输入文案。
  final String? paramsPlaceholder;
  final RuleExecResult? runningResult;
  final WidgetBuilder? toolWidget;
  final String compileInfo;
  final bool showCompileInfo;
  final bool showOutputsInfo;
  final int initialIndex;
  final VoidCallback? onUnfoldButtonClicked;
  final WidgetBuilder? resultPanelBuilder;

  const ScriptTestPanel({
    super.key,
    required this.showCompileInfo,
    required this.initialIndex,
    this.runningResult,
    this.showOutputsInfo = true,
    this.paramsController,
    this.paramsTitle,
    this.paramsPlaceholder,
    this.compileInfo = '',
    this.showUnfoldButton = false,
    this.onUnfoldButtonClicked,
    this.toolWidget,
    this.resultPanelBuilder,
  });

  @override
  State<StatefulWidget> createState() => _ScriptTestPanelState();
}

class _ScriptTestPanelState extends State<ScriptTestPanel> {
  var panelIndex = 1;

  Map<ScriptTestPanelTab, bool> badgeShowFlags = {
    .params: false,
    .compileInfo: false,
    .output: false,
    .runResult: false,
  };

  List<ScriptTestPanelTab> get tabs => [
    if (widget.paramsController != null) .params,
    if (widget.showCompileInfo) .compileInfo,
    if (widget.showOutputsInfo) .output,
    .runResult,
  ];

  @override
  void initState() {
    panelIndex = widget.initialIndex;
    super.initState();
  }

  @override
  void didUpdateWidget(covariant ScriptTestPanel oldWidget) {
    panelIndex = min(panelIndex, tabs.length - 1);
    if (oldWidget.compileInfo != widget.compileInfo) {
      const ScriptTestPanelTab tab = .compileInfo;
      if (tabs.length > panelIndex) {
        badgeShowFlags[tab] = tabs[panelIndex] != tab;
      }
    }
    if (oldWidget.runningResult != widget.runningResult) {
      const ScriptTestPanelTab tab = .runResult;
      if (tabs.length > panelIndex) {
        badgeShowFlags[tab] = tabs[panelIndex] != tab;
      }

      final oldOutputs = oldWidget.runningResult?.outputs;
      final newOutputs = widget.runningResult?.outputs;
      final outputsEquals = oldOutputs?.equalsAll(newOutputs ?? []) ?? false;
      if (!outputsEquals) {
        const ScriptTestPanelTab tab = .output;
        if (tabs.length > panelIndex) {
          badgeShowFlags[tab] = tabs[panelIndex] != tab;
        }
      }
    }
    super.didUpdateWidget(oldWidget);
  }

  Widget buildParamsPanel(BuildContext context) {
    return CInput(
      controller: widget.paramsController,
      placeholder: widget.paramsPlaceholder ?? l10n.pleaseInput,
      multiline: true,
      minLines: 4,
      maxLines: 4,
    );
  }

  /// 生成页签标题，参数页签允许调用方覆盖文案。
  String _tabTitle(ScriptTestPanelTab tab) {
    if (tab == .params && widget.paramsTitle != null) {
      return widget.paramsTitle!;
    }
    return tab.title;
  }

  Widget buildCompileInfoPanel(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFADAFB6)),
        borderRadius: BorderRadius.circular(4),
      ),
      padding: const EdgeInsets.all(8),
      child: SizedBox(
        height: 120,
        child: ScriptCompileHighLight(compileInfo: widget.compileInfo),
      ),
    );
  }

  Widget buildOutPutsInfoPanel(BuildContext context) {
    final outputs = widget.runningResult?.outputs ?? [];

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFADAFB6)),
        borderRadius: BorderRadius.circular(4),
      ),
      padding: const EdgeInsets.all(8),
      child: ListView.builder(
        itemCount: outputs.length,
        itemBuilder: (context, index) {
          return RuleLogLineHighLight(log: outputs[index]);
        },
      ),
    );
  }

  Widget buildRunningResultPanel(BuildContext context) {
    Widget child = const SizedBox.shrink();
    if (widget.resultPanelBuilder != null) {
      child = widget.resultPanelBuilder!.call(context);
    } else {
      if (widget.runningResult != null) {
        child = RuleResultHighLight(result: widget.runningResult!);
      }
    }
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 120),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFADAFB6)),
        borderRadius: BorderRadius.circular(4),
      ),
      padding: const EdgeInsets.all(8),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            CSeg(
              selectedIndex: panelIndex,
              options: tabs.map((tab) {
                const ScriptTestPanelTab paramsTab = .params;
                final showBadge = tab != paramsTab && (badgeShowFlags[tab] ?? false);
                return Row(
                  children: [
                    Text(_tabTitle(tab)),
                    if (showBadge)
                      Container(
                        margin: 4.insetL,
                        child: const Dot(radius: 3.0, color: Colors.green),
                      ),
                  ],
                );
              }).toList(),
              onChanged: (index) {
                setState(() {
                  panelIndex = index;
                  if (tabs.length > index) {
                    badgeShowFlags[tabs[index]] = false;
                  }
                });
              },
            ),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ?widget.toolWidget?.call(context),
                  if (widget.showUnfoldButton)
                    CIconButton(
                      size: .md,
                      tooltip: l10n.scriptTestPanelCollapseTooltip,
                      onPressed: widget.onUnfoldButtonClicked,
                      icon: const Icon(
                        Icons.keyboard_arrow_down,
                        size: 20,
                        color: Colors.blueGrey,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Expanded(
          child: IndexedStack(
            index: panelIndex,
            children: [
              if (widget.paramsController != null) buildParamsPanel(context),
              if (widget.showCompileInfo) buildCompileInfoPanel(context),
              if (widget.showOutputsInfo) buildOutPutsInfoPanel(context),
              buildRunningResultPanel(context),
            ],
          ),
        ),
      ],
    );
  }
}
