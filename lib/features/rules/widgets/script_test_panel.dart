import 'dart:math';

import 'package:clipshare/features/rules/enums/script_test_panel_tab.dart';
import 'package:clipshare/features/rules/widgets/rule_result_highlight.dart';
import 'package:clipshare/features/rules/widgets/script_compile_info_highlight.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/list_extension.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/models/rule/rule_exec_result.dart';
import 'package:clipshare/shared/widgets/base/tiny_segmented_control.dart';
import 'package:clipshare/shared/widgets/dot.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';

import 'rule_log_line_highlight.dart';

typedef WidgetBuilder = Widget Function(BuildContext context);

class ScriptTestPanel extends StatefulWidget {
  final bool showUnfoldButton;
  final TextEditingController? paramsController;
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
    ScriptTestPanelTab.params: false,
    ScriptTestPanelTab.compileInfo: false,
    ScriptTestPanelTab.output: false,
    ScriptTestPanelTab.runResult: false,
  };

  List<ScriptTestPanelTab> get tabs => [
    if (widget.paramsController != null) ScriptTestPanelTab.params,
    if (widget.showCompileInfo) ScriptTestPanelTab.compileInfo,
    if (widget.showOutputsInfo) ScriptTestPanelTab.output,
    ScriptTestPanelTab.runResult,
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
      const tab = ScriptTestPanelTab.compileInfo;
      if (tabs.length > panelIndex) {
        badgeShowFlags[tab] = tabs[panelIndex] != tab;
      }
    }
    if (oldWidget.runningResult != widget.runningResult) {
      const tab = ScriptTestPanelTab.runResult;
      if (tabs.length > panelIndex) {
        badgeShowFlags[tab] = tabs[panelIndex] != tab;
      }

      final oldOutputs = oldWidget.runningResult?.outputs;
      final newOutputs = widget.runningResult?.outputs;
      final outputsEquals = oldOutputs?.equalsAll(newOutputs ?? []) ?? false;
      if (!outputsEquals) {
        const tab = ScriptTestPanelTab.output;
        if (tabs.length > panelIndex) {
          badgeShowFlags[tab] = tabs[panelIndex] != tab;
        }
      }
    }
    super.didUpdateWidget(oldWidget);
  }

  Widget buildParamsPanel(BuildContext context) {
    return TextField(
      controller: widget.paramsController,
      maxLines: 4,
      decoration: InputDecoration(
        border: const OutlineInputBorder(),
        hintText: l10n.pleaseInput,
      ),
    );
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
            TinySegmentedControl(
              options: tabs.map((tab) {
                const paramsTab = ScriptTestPanelTab.params;
                final showBadge = tab != paramsTab && (badgeShowFlags[tab] ?? false);
                return Row(
                  children: [
                    Text(tab.title),
                    if (showBadge)
                      Container(
                        margin: 4.insetL,
                        child: const Dot(radius: 3.0, color: Colors.green),
                      ),
                  ],
                );
              }).toList(),
              selectedBackgroundColor: Colors.blueGrey,
              selectedColor: Colors.white,
              backgroundColor: context.isDarkMode ? const Color(0xff2e3b42) : const Color(0xffdde1e3),
              onSelected: (index) {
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
                    CTooltip(
                      message: l10n.scriptTestPanelCollapseTooltip,
                      child: IconButton(
                        onPressed: widget.onUnfoldButtonClicked,
                        icon: const Icon(
                          Icons.keyboard_arrow_down,
                          size: 20,
                          color: Colors.blueGrey,
                        ),
                        visualDensity: VisualDensity.compact,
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
