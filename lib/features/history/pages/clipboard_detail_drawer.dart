import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/core/database/tables/operation_record.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/features/history/providers/history_provider.dart';
import 'package:clipshare/features/history/widgets/card/history_tag_row.dart';
import 'package:clipshare/features/history/widgets/clipboard_source_head.dart';
import 'package:clipshare/features/history/widgets/history_drawer_content.dart';
import 'package:clipshare/features/home/providers/drawer_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/utils/consumer_wrapper.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/base/drawer_info_row.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ClipboardDetailDrawer extends ConsumerStatefulWidget {
  final History history;
  final bool modifyMode;

  const ClipboardDetailDrawer({
    super.key,
    required this.history,
    this.modifyMode = false,
  });

  @override
  ConsumerState<ClipboardDetailDrawer> createState() {
    return _ClipboardDetailDrawerState();
  }
}

class _ClipboardDetailDrawerState extends ConsumerState<ClipboardDetailDrawer> {
  bool _editing = false;
  final editController = TextEditingController();

  /// 展示态使用的历史记录快照。
  ///
  /// 抽屉 widget 实例由 push 时创建并缓存在 MultiDrawerController 栈中，
  /// 不会随 historiesProvider 刷新而重建，保存修改后需手动同步此快照，
  /// 否则 Content/sizeText 等仍渲染旧值。
  late History _history;

  Snowflake get idGenerator => ref.read(idProvider);

  BaseDeviceInfo get self => ref.read(localDeviceInfoProvider).requireValue.baseDeviceInfo;

  SyncPushNotifier get _syncPushNotifier => ref.read(syncPushProvider.notifier);

  /// 是否允许修改内容：文本与短信记录可直接编辑。
  bool get _editable => _history.isText || _history.isSms;

  @override
  void initState() {
    super.initState();
    _history = widget.history;
    _editing = widget.modifyMode && _editable;
    editController.text = widget.history.content;
  }

  @override
  void dispose() {
    editController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final drawer = ref.watch(drawerProvider);
    final drawerWidth = drawer.width;
    final wide = drawerWidth > defaultDrawerWidth;
    final fullPageWidth = context.screenWidth * wideDrawerWidthRatio;
    final sp = context.cSpacings;
    return CDrawerPanel(
      title: l10n.clipboardContent,
      closeTooltip: l10n.close,
      onClose: () {
        drawer.controller.popWithAnimation();
      },
      footer: _buildFooter(context, wide, fullPageWidth),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipboardSourceHead(
            history: _history,
            onAdded: (appInfo) {
              // 抽屉使用本地快照渲染，来源新增后需同步快照，否则 header 仍展示旧来源
              setState(() {
                _history = _history.copyWith(
                  source: Value(appInfo.appId),
                );
              });
            },
            onDeleted: () {
              // 抽屉使用本地快照渲染，来源清除后需同步快照，否则 header 仍展示旧来源
              setState(() {
                _history = _history.copyWith(
                  source: const Value<String?>(null),
                );
              });
            },
          ),
          SizedBox(height: sp.sp5),
          _buildInfoRows(context),
          SizedBox(height: sp.sp5),
          HistoryTagRow(
            hisId: _history.id,
            wrap: true,
            showAddButton: true,
          ),
          SizedBox(height: sp.sp5),
          Expanded(child: _buildContent(context)),
        ],
      ),
    );
  }

  /// 设备 / 时间 / 字数或大小。
  Widget _buildInfoRows(BuildContext context) {
    final theme = context.currentTheme;
    final colors = context.appColors;
    final valueStyle = theme.textTheme.bodyMedium?.copyWith(color: colors.ink);
    return Column(
      children: [
        DrawerInfoRow(
          label: l10n.device,
          value: consumerWrapper(
            (context, ref) => _buildDeviceValue(ref, valueStyle),
          ),
        ),
        DrawerInfoRow(
          label: l10n.time,
          value: Text(_history.timeStr, style: valueStyle),
        ),
        DrawerInfoRow(
          label: _history.sizeByWords ? l10n.wordCount : l10n.contentSize,
          value: Text(_history.sizeText, style: valueStyle),
        ),
      ],
    );
  }

  /// 来源设备名称。
  Widget _buildDeviceValue(
    WidgetRef ref,
    TextStyle? style,
  ) {
    final deviceState = ref.watch(deviceProvider).requireValue;
    return Text(
      deviceState.getStoredName(_history.devId) ?? unknownDeviceName,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.right,
      style: style,
    );
  }

  /// 底栏：展示态为展开/收起与修改内容；编辑态为取消/保存。
  Widget _buildFooter(
    BuildContext context,
    bool wide,
    double fullPageWidth,
  ) {
    if (_editing) {
      final sp = context.cSpacings;
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          CButton(
            tone: .plain,
            label: l10n.dialogCancelText,
            onPressed: _cancelEdit,
          ),
          SizedBox(width: sp.sp2),
          CButton(
            label: l10n.save,
            onPressed: _requestSave,
          ),
        ],
      );
    }
    final drawerNotifier = ref.read(drawerProvider.notifier);
    return Row(
      children: [
        CIconButton(
          tooltip: wide ? l10n.fold : l10n.unfold,
          onPressed: () {
            drawerNotifier.resetWidth(
              wide ? defaultDrawerWidth : fullPageWidth,
            );
          },
          icon: Icon(
            wide ? Icons.keyboard_double_arrow_right : Icons.keyboard_double_arrow_left,
          ),
        ),
        const Spacer(),
        if (_editable)
          CIconButton(
            tooltip: l10n.modifyContent,
            onPressed: _beginEdit,
            icon: const Icon(Icons.edit),
          ),
      ],
    );
  }

  /// 内容区：编辑态为输入框，展示态按类型渲染。
  Widget _buildContent(BuildContext context) {
    if (_editing) {
      return _buildEditor(context);
    }
    return HistoryDrawerContentView(
      history: _history,
      filePathSelectable: true,
      detailMode: true,
    );
  }

  /// 全内容编辑框，铺满内容区。
  Widget _buildEditor(BuildContext context) {
    final theme = context.currentTheme;
    final colors = context.appColors;
    final radii = context.cRadii;
    final sp = context.cSpacings;
    final border = OutlineInputBorder(
      borderRadius: radii.borderMd,
      borderSide: BorderSide.none,
    );
    return TextField(
      controller: editController,
      textAlignVertical: TextAlignVertical.top,
      textAlign: TextAlign.left,
      expands: true,
      maxLines: null,
      style: theme.textTheme.bodyMedium?.copyWith(color: colors.ink),
      decoration: InputDecoration(
        filled: true,
        fillColor: colors.panelFill,
        border: border,
        enabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: radii.borderMd,
          borderSide: BorderSide(color: colors.brand, width: 1.5),
        ),
        contentPadding: EdgeInsets.all(sp.sp3),
      ),
    );
  }

  void _beginEdit() {
    setState(() {
      editController.text = _history.content;
      _editing = true;
    });
  }

  void _cancelEdit() {
    setState(() {
      editController.text = _history.content;
      _editing = false;
    });
  }

  /// 保存前二次确认。
  void _requestSave() {
    dialogManager.tips(
      context,
      text: l10n.confirmModifyContent,
      actions: DialogActions(
        confirm: DialogAction(
          onPressed: _confirmModify,
        ),
        cancel: const DialogAction(),
      ),
    );
  }

  ///确认修改内容
  Future<void> _confirmModify() async {
    final history = _history.copyWith(
      content: editController.text,
      size: editController.text.length,
      updateTime: Value(DateTime.now().toString()),
    );
    final db = await ref.read(appDbProvider.future);
    final cnt = await db.historyDao.updateHistory(history);
    final success = cnt == 1;
    if (success) {
      setState(() {
        _editing = false;
        _history = history;
      });
      var opRecord = newOperationRecord(
        idGenerator,
        self,
        .history,
        .update,
        history.id.toString(),
      );
      await db.operationRecordDao.add(opRecord);
      await _syncPushNotifier.pushRecord(opRecord);
      if (!mounted) {
        return;
      }
      toast.success(context, l10n.updateSuccess);
      final histories = ref.read(historiesProvider.notifier);
      histories.addDelta(
        HistoryDeltaEvent(history: history, operation: .update),
      );
    } else {
      if (!mounted) {
        return;
      }
      toast.error(context, l10n.updateFailed);
    }
  }
}
