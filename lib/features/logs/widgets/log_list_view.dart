import 'dart:io';

import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/extensions/file_extension.dart';
import 'package:clipshare/features/home/providers/drawer_provider.dart';
import 'package:clipshare/features/logs/pages/log_detail_page.dart';
import 'package:clipshare/features/logs/providers/log_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/routing/app_routes.dart';
import 'package:clipshare/shared/constants/ui_constants.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/base/sub_page_scope.dart';
import 'package:clipshare/shared/widgets/loading/loading.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const _tag = 'LogListView';

/// 日志文件列表，支持刷新、清空、生成 Android 日志与打开详情。
class LogListView extends ConsumerWidget {
  final bool showHeader;
  final EdgeInsetsGeometry padding;

  const LogListView({
    super.key,
    this.showHeader = true,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logsAsync = ref.watch(logsProvider);
    return RefreshIndicator(
      onRefresh: () async {
        final logs = ref.read(logsProvider.notifier);
        await logs.refresh();
      },
      child: Padding(
        padding: padding,
        child: Column(
          children: [
            if (showHeader)
              Padding(
                padding: 10.insetH,
                child: const _LogListHeader(),
              ),
            if (Platform.isAndroid)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 5),
                child: CButton(
                  onPressed: () => _generateAndroidLog(context, ref),
                  leading: const Icon(Icons.article, color: Colors.blueGrey),
                  label: l10n.generateTodayAndroidLog,
                ),
              ),
            Expanded(
              child: logsAsync.when(
                loading: () => const Loading(),
                error: (error, stack) => CEmpty(text: error.toString()),
                data: (logs) {
                  if (logs.isEmpty) {
                    return Stack(
                      children: [
                        ListView(),
                        CEmpty(text: l10n.emptyData),
                      ],
                    );
                  }
                  return ListView.builder(
                    itemCount: logs.length,
                    itemBuilder: (ctx, i) {
                      return Column(
                        children: [
                          CRowTile(
                            padding: const EdgeInsets.all(16),
                            splashColor: context.appColors.ink.withValues(alpha: 0.12),
                            onTap: () => _openLogDetail(context, ref, logs[i]),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    logs[i].fileName,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(logs[i].lengthSync().sizeStr),
                              ],
                            ),
                          ),
                          Visibility(
                            visible: i != logs.length - 1,
                            child: const Divider(
                              indent: 16,
                              endIndent: 16,
                              height: 1,
                              thickness: 1,
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 打开日志详情：小屏走 go_router，设置弹窗内走二级页，其余大屏沿用通用抽屉。
  Future<void> _openLogDetail(BuildContext context, WidgetRef ref, File file) async {
    if (context.isCompactScreen) {
      await context.pushNamed(
        AppRoutes.logDetail.name,
        extra: LogDetailRouteArgs(file: file),
      );
      return;
    }
    final subPageScope = SubPageScope.maybeOf(context);
    if (subPageScope != null) {
      subPageScope.controller.open(LogDetailPage(file: file, embedded: true));
      return;
    }
    final drawerNotifier = ref.read(drawerProvider.notifier);
    drawerNotifier.resetWidth(context.screenWidth * wideDrawerWidthRatio);
    final drawer = ref.read(drawerProvider);
    drawer.controller.push(
      LogDetailPage(file: file),
      () {
        drawerNotifier.resetWidth();
        return true;
      },
    );
  }

  /// 生成当天的 Android 系统日志并刷新列表。
  Future<void> _generateAndroidLog(BuildContext context, WidgetRef ref) async {
    final dialog = dialogManager.loading(context, loadingText: l10n.pleaseWait);
    var success = false;
    try {
      await Future.delayed(500.ms);
      await logger.writeAndroidLogToday();
      final logs = ref.read(logsProvider.notifier);
      await logs.refresh();
      success = true;
    } catch (err, stack) {
      logger.error(_tag, err, stack);
    } finally {
      await dialog.close();
    }
    if (!context.mounted) {
      return;
    }
    if (success) {
      toast.success(context, l10n.done);
    } else {
      toast.error(context, l10n.failed);
    }
  }
}

class _LogListHeader extends StatelessWidget {
  const _LogListHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(l10n.logPageAppBarTitle),
        const LogClearButton(),
      ],
    );
  }
}

class LogClearButton extends ConsumerWidget {
  const LogClearButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return CIconButton(
      size: .md,
      tone: .danger,
      tooltip: l10n.clear,
      onPressed: () {
        late DialogController dialog;
        dialog = dialogManager.open(
          context,
          CDialogPanel(
            title: l10n.tips,
            maxWidth: dialogFormMaxWidth,
            body: Text(l10n.logSettingsDeleteLogFilesDialogContent),
            actions: [
              CButton(
                onPressed: () {
                  dialog.close();
                },
                label: l10n.dialogCancelText,
              ),
              CButton(
                onPressed: () async {
                  final logs = ref.read(logsProvider.notifier);
                  await logs.clear();
                  await dialog.close();
                },
                label: l10n.dialogConfirmText,
              ),
            ],
          ),
        );
      },
      icon: const Icon(
        Icons.cleaning_services_rounded,
        color: Colors.blueGrey,
        size: 17,
      ),
    );
  }
}
