import 'dart:async';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/clipboard/local_app_info.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/features/app_selection/app_selection_entry.dart';
import 'package:clipshare/features/history/providers/history_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_icon.dart';

/// 历史详情抽屉的来源区：来源图标、名称与清除入口；无来源时展示添加入口。
class ClipboardSourceHead extends ConsumerWidget {
  final History history;
  final Function(AppInfo appInfo) onAdded;
  final Function() onDeleted;

  const ClipboardSourceHead({
    super.key,
    required this.history,
    required this.onAdded,
    required this.onDeleted,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final source = history.source;
    if (source == null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: CChip(
          onTap: () {
            unawaited(_openSourceSelection(context, ref));
          },
          leading: const Icon(Icons.add),
          label: l10n.source,
        ),
      );
    }
    final theme = context.currentTheme;
    final colors = context.appColors;
    final radii = context.cRadii;
    final sp = context.cSpacings;
    final appInfo = ref.watch(clipboardSourceProvider).value?.getAppInfoByAppId(source);
    return Row(
      children: [
        ClipRRect(
          borderRadius: radii.borderMd,
          child: AppIcon(
            appId: source,
            iconSize: 44,
          ),
        ),
        SizedBox(width: sp.sp3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                appInfo?.name ?? l10n.unknown,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 2),
              Text(
                l10n.source,
                style: theme.textTheme.bodyMedium?.copyWith(color: colors.muted),
              ),
            ],
          ),
        ),
        CIconButton(
          tooltip: l10n.clearSource,
          onPressed: () {
            unawaited(_confirmClearSource(context, ref));
          },
          icon: const Icon(Icons.link_off),
          size: .sm,
          color: colors.muted,
        ),
      ],
    );
  }

  /// 打开来源选择页，按当前条目所属设备列出来源库中的应用；选中后写入来源并通知列表刷新。
  Future<void> _openSourceSelection(BuildContext context, WidgetRef ref) async {
    final deviceState = ref.read(deviceProvider).value;
    final devId = history.devId;
    await showAppSelection(
      context,
      AppSelectionRouteArgs(
        limit: 1,
        loadDeviceName: (deviceId) => deviceState?.getStoredName(deviceId) ?? l10n.unknown,
        loadAppInfos: () async {
          final sourceState = ref.read(clipboardSourceProvider).value;
          final list = (sourceState?.appInfos ?? <AppInfo>[])
              .where((item) => item.devId == devId)
              .map((item) => LocalAppInfo.fromAppInfo(item, false))
              .toList();
          return list;
        },
        onSelectedDone: (selected) async {
          if (selected.isEmpty) {
            return;
          }
          final appInfo = selected[0];
          final id = history.id;
          final db = await ref.read(appDbProvider.future);
          final self = ref.read(localDeviceInfoProvider).requireValue.baseDeviceInfo;
          final syncPushNotifier = ref.read(syncPushProvider.notifier);
          final success = await db.historyDao.updateHistorySourceAndNotify(
            id,
            appInfo.appId,
            ref.read(idProvider),
            self,
            syncPushNotifier,
          );
          if (!context.mounted) return;
          if (success) {
            // 同步更新列表内存中的来源并通知刷新
            final updated = history.copyWith(source: Value(appInfo.appId));
            ref
                .read(historiesProvider.notifier)
                .addDelta(
                  HistoryDeltaEvent(
                    history: updated,
                    operation: .update,
                  ),
                );
            toast.success(context, l10n.updateSuccess);
            onAdded(appInfo);
          } else {
            toast.warn(context, l10n.updateFailed);
          }
        },
      ),
    );
  }

  /// 弹出清除来源确认框。
  Future<void> _confirmClearSource(
    BuildContext context,
    WidgetRef ref,
  ) async {
    await dialogManager.tips(
      context,
      text: l10n.clearSourceConfirmText,
      actions: DialogActions(
        cancel: const DialogAction(),
        confirm: DialogAction(
          onPressed: () {
            unawaited(_clearSource(context, ref));
          },
        ),
      ),
    );
  }

  /// 清除历史来源，成功后清理未使用来源信息并通知列表刷新。
  Future<void> _clearSource(BuildContext context, WidgetRef ref) async {
    final id = history.id;
    final db = await ref.read(appDbProvider.future);
    final self = ref.read(localDeviceInfoProvider).requireValue.baseDeviceInfo;
    final syncPushNotifier = ref.read(syncPushProvider.notifier);
    final success = await db.historyDao.clearHistorySourceAndNotify(
      id,
      ref.read(idProvider),
      self,
      syncPushNotifier,
    );
    if (success) {
      ref
          .read(historiesProvider.notifier)
          .addDelta(
            HistoryDeltaEvent(
              history: history.copyWith(source: const Value<String?>(null)),
              operation: .update,
            ),
          );
      // 移除未使用的剪贴板来源信息
      final clipboardSource = ref.read(clipboardSourceProvider.notifier);
      await clipboardSource.removeNotUsed();
      if (context.mounted) {
        toast.success(context, l10n.clearSuccess);
      }
      onDeleted();
    } else {
      if (context.mounted) {
        toast.warn(context, l10n.clearFailed);
      }
    }
  }
}
