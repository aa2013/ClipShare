import 'dart:convert';

import 'package:clipshare/core/services/script/script_provider.dart';
import 'package:clipshare/core/services/script/script_template.dart';
import 'package:clipshare/features/rules/widgets/lua_code_edit_view.dart';
import 'package:clipshare/features/rules/widgets/script_test_panel.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/models/script/script_exec_result.dart';
import 'package:clipshare/shared/models/script/script_item.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/app_bar_back_button.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';

/// 自定义脚本详情入口页。
///
/// 自身只负责从 [scriptsProvider] 取选中的脚本；实际编辑表单交由
/// [_ScriptDetailView] 承载，并用脚本 id 作 key，切换脚本时重建表单状态。
class ScriptDetail extends ConsumerWidget {
  const ScriptDetail({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final script = ref.watch(
      scriptsProvider.select((asyncValue) => asyncValue.value?.selectedScript),
    );
    if (script == null) {
      return CEmpty(text: l10n.emptyData);
    }
    return _ScriptDetailView(key: ValueKey(script.id), script: script);
  }
}

class _ScriptDetailView extends ConsumerStatefulWidget {
  final ScriptItem script;

  const _ScriptDetailView({
    super.key,
    required this.script,
  });

  @override
  ConsumerState<_ScriptDetailView> createState() => _ScriptDetailViewState();
}

class _ScriptDetailViewState extends ConsumerState<_ScriptDetailView> {
  final nameController = TextEditingController();
  final descriptionController = TextEditingController();
  final codeController = CodeLineEditingController();
  final testContentController = TextEditingController();

  Set<HistoryContentType> supportedTypes = {};
  var enabled = false;
  var compileInfo = '';
  ScriptExecResult? _testResult;
  var testing = false;
  var autoWrapText = false;
  var shouldSave = false;
  var panelRevision = 0;
  var panelInitialIndex = 0;
  var _synchronizing = false;

  ScriptsNotifier get _scripts => ref.read(scriptsProvider.notifier);

  @override
  void initState() {
    super.initState();
    _loadFromScript(widget.script);
    nameController.addListener(_onFieldChanged);
    descriptionController.addListener(_onFieldChanged);
    codeController.addListener(_onCodeChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _compileCode();
    });
  }

  @override
  void dispose() {
    nameController.removeListener(_onFieldChanged);
    descriptionController.removeListener(_onFieldChanged);
    codeController.removeListener(_onCodeChanged);
    nameController.dispose();
    descriptionController.dispose();
    codeController.dispose();
    testContentController.dispose();
    super.dispose();
  }

  /// 将表单字段同步为指定脚本的值，同步期间忽略文本监听。
  void _loadFromScript(ScriptItem script) {
    _synchronizing = true;
    try {
      nameController.text = script.name;
      descriptionController.text = script.description;
      supportedTypes = {...script.supportedTypes};
      enabled = script.enabled;
      codeController.text = script.scriptContent.trim().isEmpty
          ? scriptTemplateLua
          : script.scriptContent;
    } finally {
      _synchronizing = false;
    }
  }

  /// 外部脚本数据更新且表单无未保存修改时刷新表单内容。
  @override
  void didUpdateWidget(covariant _ScriptDetailView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_sameScriptFields(oldWidget.script, widget.script)) {
      return;
    }
    final current = _buildItem();
    if (_isDirtyAgainst(oldWidget.script, current)) {
      return;
    }
    _loadFromScript(widget.script);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _compileCode();
    });
  }

  /// 在帧结束后刷新表单，避免文本控制器挂载阶段触发构建期 setState。
  void _scheduleRebuild() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      setState(() {});
    });
  }

  void _onFieldChanged() {
    if (_synchronizing) {
      return;
    }
    _scheduleRebuild();
  }

  void _onCodeChanged() {
    if (_synchronizing) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _compileCode();
    });
  }

  /// 编译当前代码并更新编译结果展示。
  void _compileCode() {
    final code = codeController.text;
    if (code.trim().isEmpty) {
      setState(() {
        compileInfo = l10n.ruleCompileFailedPrefix(l10n.ruleCompileCodeEmpty);
      });
      return;
    }
    try {
      final error = _scripts.compileScript(code);
      setState(() {
        compileInfo = error == null
            ? l10n.ruleCompileSuccess
            : l10n.ruleCompileFailedPrefix(error);
      });
    } catch (err, stack) {
      setState(() {
        compileInfo = l10n.ruleCompileFailedPrefix('$err\n$stack');
      });
    }
  }

  /// 根据当前表单构造脚本条目，供保存与测试使用。
  ScriptItem _buildItem() {
    return ScriptItem(
      id: widget.script.id,
      name: nameController.text.trim(),
      description: descriptionController.text.trim(),
      supportedTypes: {...supportedTypes},
      scriptContent: codeController.text,
      enabled: enabled,
      order: widget.script.order,
      version: widget.script.version,
      isNewData: widget.script.isNewData,
    );
  }

  /// 判断表单相对指定脚本是否存在未保存修改。
  bool _isDirtyAgainst(ScriptItem origin, ScriptItem current) {
    if (origin.isNewData) {
      return true;
    }
    return current.name != origin.name ||
        current.description != origin.description ||
        current.enabled != origin.enabled ||
        current.scriptContent != origin.scriptContent ||
        !_sameTypes(current.supportedTypes, origin.supportedTypes);
  }

  /// 判断表单相对当前选中的脚本是否存在未保存修改。
  bool _isDirty(ScriptItem current) {
    return _isDirtyAgainst(widget.script, current);
  }

  /// 比较两个脚本条目的可编辑字段是否一致。
  bool _sameScriptFields(ScriptItem a, ScriptItem b) {
    return a.name == b.name &&
        a.description == b.description &&
        a.enabled == b.enabled &&
        a.scriptContent == b.scriptContent &&
        a.isNewData == b.isNewData &&
        _sameTypes(a.supportedTypes, b.supportedTypes);
  }

  /// 比较两个历史类型集合是否一致。
  bool _sameTypes(Set<HistoryContentType> a, Set<HistoryContentType> b) {
    return a.length == b.length && a.containsAll(b);
  }

  /// 保存脚本：校验字段与编译结果后写入并刷新 Lua 函数。
  Future<void> _save() async {
    final current = _buildItem();
    final validation = current.validate();
    if (validation != null) {
      toast.warn(context, validation);
      return;
    }
    final compileError = _scripts.compileScript(current.scriptContent);
    if (compileError != null) {
      toast.warn(context, l10n.ruleCompileFailedPrefix(compileError));
      return;
    }
    final success = await _scripts.saveScript(widget.script, current);
    if (!mounted) {
      return;
    }
    if (!success) {
      toast.error(context, l10n.saveFailed);
      return;
    }
    toast.success(context, l10n.saveSuccess);
    setState(() {});
  }

  /// 使用测试内容运行当前脚本并展示解析后的结果。
  Future<void> _runTest() async {
    final current = _buildItem();
    if (current.scriptContent.trim().isEmpty) {
      toast.warn(context, l10n.scriptContentRequired);
      return;
    }
    setState(() {
      testing = true;
    });
    final testType = supportedTypes.contains(HistoryContentType.text)
        ? HistoryContentType.text
        : supportedTypes.firstWhere(
            (type) => type.scriptSupported,
            orElse: () => HistoryContentType.text,
          );
    final result = await _scripts.testScript(
      code: current.scriptContent,
      content: testContentController.text,
      type: testType,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      testing = false;
      _testResult = result;
      panelInitialIndex = 2;
      panelRevision++;
    });
  }

  /// 清空当前选中与草稿状态，供小屏返回时回收详情选择。
  void _clearSelection() {
    if (widget.script.isNewData) {
      _scripts.discardDraftScript(widget.script);
    }
    _scripts.updateActiveItemChanged(false);
    _scripts.updateSelectedScript(null);
  }

  /// 渲染脚本测试结果面板内容。
  Widget _buildTestResult(BuildContext context) {
    if (testing) {
      return const Center(child: CircularProgressIndicator());
    }
    final result = _testResult;
    if (result == null) {
      return const SizedBox.shrink();
    }
    if (!result.success) {
      return CSelectableText(
        result.errorMsg ?? l10n.scriptInvalidResult,
        style: const TextStyle(color: Colors.red),
      );
    }
    final output = result.output!;
    final data = <String, dynamic>{
      'content': output.content,
      if (output.hasExtracted) 'extracted': output.extracted,
      'persist': output.persist,
    };
    const encoder = JsonEncoder.withIndent('  ');
    return CSelectableText(encoder.convert(data));
  }

  /// 构建适用类型选择区：未开放类型保持展示但不可点击。
  Widget _buildSupportedTypes() {
    return Wrap(
      spacing: 5,
      runSpacing: 5,
      children: [
        for (final type in HistoryContentType.scriptTypes)
          if (type.scriptSupported)
            CChip(
              label: type.label,
              selected: supportedTypes.contains(type),
              onTap: () {
                setState(() {
                  if (!supportedTypes.remove(type)) {
                    supportedTypes.add(type);
                  }
                });
              },
            )
          else
            CTooltip(
              message: l10n.scriptTypeNotSupported,
              child: Opacity(
                opacity: 0.5,
                child: CChip(
                  label: type.label,
                  selected: supportedTypes.contains(type),
                ),
              ),
            ),
      ],
    );
  }

  /// 构建表单分区标题。
  Widget _buildSectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(color: Colors.blueGrey),
    );
  }

  /// 构建脚本详情滚动表单主体及底部测试面板。
  Widget _buildBody(BuildContext context, bool saveEnabled) {
    return SingleChildScrollView(
      padding: 5.insetAll,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(l10n.scriptDetailNameLabel),
          const SizedBox(height: 5),
          CInput(
            controller: nameController,
            placeholder: l10n.scriptDetailNameHint,
          ),
          const SizedBox(height: 10),
          _buildSectionTitle(l10n.scriptDetailDescriptionLabel),
          const SizedBox(height: 5),
          CInput(
            controller: descriptionController,
            placeholder: l10n.scriptDetailDescriptionHint,
            multiline: true,
            minLines: 2,
            maxLines: 3,
          ),
          const SizedBox(height: 10),
          _buildSectionTitle(l10n.scriptDetailSupportedTypesLabel),
          const SizedBox(height: 5),
          _buildSupportedTypes(),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildSectionTitle(l10n.enable),
              const Spacer(),
              CSwitch(
                value: enabled,
                onChanged: (value) {
                  setState(() {
                    enabled = value;
                  });
                  return true;
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildSectionTitle(l10n.ruleDetailScriptTab),
              const Spacer(),
              CIconButton(
                size: .sm,
                tooltip: l10n.ruleDetailAutoWrapTooltip,
                onPressed: () {
                  setState(() {
                    autoWrapText = !autoWrapText;
                  });
                },
                icon: Icon(
                  Icons.wrap_text,
                  size: 18,
                  color: autoWrapText ? Colors.blueGrey : Colors.grey,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          SizedBox(
            height: 240,
            child: LuaCodeEditView(
              controller: codeController,
              autoWrapText: autoWrapText,
              onSaveShortcutTriggered: _save,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 180,
            child: ScriptTestPanel(
              key: ValueKey(panelRevision),
              paramsController: testContentController,
              paramsTitle: l10n.scriptTestContentLabel,
              paramsPlaceholder: l10n.scriptTestContentPlaceholder,
              showCompileInfo: true,
              showOutputsInfo: false,
              compileInfo: compileInfo,
              initialIndex: panelInitialIndex,
              resultPanelBuilder: _buildTestResult,
              toolWidget: (context) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CIconButton(
                      size: .md,
                      tooltip: l10n.ruleDetailRunTestTooltip,
                      onPressed: testing ? null : _runTest,
                      icon: testing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(
                              Icons.play_arrow,
                              size: 20,
                              color: Colors.green,
                            ),
                    ),
                    CIconButton(
                      size: .md,
                      tooltip: l10n.save,
                      onPressed: saveEnabled ? _save : null,
                      icon: Icon(
                        Icons.save,
                        size: 20,
                        color: saveEnabled ? Colors.blueGrey : Colors.grey,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = _buildItem();
    final dirty = _isDirty(current);
    if (dirty != shouldSave) {
      shouldSave = dirty;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        _scripts.updateActiveItemChanged(shouldSave);
      });
    }
    final body = _buildBody(context, shouldSave);
    if (context.isCompactScreen) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: CAppBar(
          leading: const AppBarBackButton(),
          icon: const Icon(Icons.auto_fix_high_rounded),
          title: l10n.scriptDetailPageTitle,
        ),
        body: PopScope(
          canPop: !shouldSave,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) {
              _clearSelection();
              return;
            }
            dialogManager.tips(
              context,
              text: l10n.unsavedTips,
              actions: DialogActions(
                cancel: const DialogAction(),
                confirm: DialogAction(
                  onPressed: () {
                    _clearSelection();
                    context.pop();
                  },
                ),
              ),
            );
          },
          child: SafeArea(child: body),
        ),
      );
    }
    return body;
  }
}
