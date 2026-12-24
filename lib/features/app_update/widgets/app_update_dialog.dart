import 'dart:io';

import 'package:clipshare/core/runtime/app_update/app_update_provider.dart';
import 'package:clipshare/core/runtime/app_update/models/app_update_check_result.dart';
import 'package:clipshare/core/runtime/app_update/utils/app_update_installer.dart';
import 'package:clipshare/core/settings/app_paths/app_paths_provider.dart';
import 'package:clipshare/features/app_update/widgets/app_update_download_dialog.dart';
import 'package:clipshare/features/app_update/widgets/app_update_installer_selector.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/constants/ui_constants.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/models/app/update_log.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/widgets/app_version_label.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 更新说明与操作界面；只通过 runtime 写入跳过版本。
class AppUpdateDialog extends ConsumerStatefulWidget {
  final AppUpdateCheckResult result;
  final BuildContext hostContext;
  final Future<void> Function() onClose;

  const AppUpdateDialog({
    super.key,
    required this.result,
    required this.hostContext,
    required this.onClose,
  });

  @override
  ConsumerState<AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends ConsumerState<AppUpdateDialog> {
  late final List<String> _types;
  late final ValueNotifier<String?> _selectedType;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _types = AppUpdateInstaller.installerTypes[defaultTargetPlatform] ?? const [];
    _selectedType = ValueNotifier(_types.firstOrNull);
  }

  @override
  void dispose() {
    _selectedType.dispose();
    super.dispose();
  }

  /// 将当前版本交由 runtime 忽略，异常保持可见而不丢失操作机会。
  Future<void> _ignoreVersion() async {
    setState(() => _busy = true);
    final notifier = ref.read(appUpdateProvider.notifier);
    try {
      await notifier.ignoreVersion(widget.result.logs.first.version.code);
      await widget.onClose();
    } catch (error, stack) {
      logger.error('AppUpdateDialog', '$error', stack);
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  /// 在关闭更新提示前捕获所有输入，下载窗口不再访问已释放的 notifier。
  Future<void> _download() async {
    setState(() => _busy = true);
    final host = widget.hostContext;
    final log = widget.result.logs.first;
    final type = _selectedType.value;
    var url = log.downloadUrl;
    try {
      final paths = ref.read(appPathsProvider).requireValue;
      final target = AppUpdateInstaller.resolve(log, paths.updateDownloadFileDirPath, installerType: type);
      url = target.url;
      await File(target.path).parent.create(recursive: true);
      if (!mounted || !host.mounted) {
        return;
      }
      await widget.onClose();
      if (!host.mounted || DialogManager.suppressTips?.call() == true) {
        return;
      }
      dialogManager.open(
        host,
        AppUpdateDownloadDialog(
          url: target.url,
          path: target.path,
          fileName: target.fileName,
          installerType: type,
          hostContext: host,
        ),
        dismissible: false,
      );
    } catch (error, stack) {
      logger.error('AppUpdateDialog', '$error', stack);
      if (mounted) {
        setState(() => _busy = false);
      }
      if (host.mounted) {
        url.askOpenUrl(host);
      }
    }
  }

  /// 依次渲染各版本的说明：首行版本号（Beta 版本追加 Beta 徽标）后接正文。
  ///
  /// Beta 徽标只挂在 [AppUpdateCheckResult.isBeta] 的首次检查结果上，
  /// 与底栏、关于页共用同一徽标组件。
  Widget _buildLogs(BuildContext context) {
    final sp = context.cSpacings;
    final colors = context.appColors;
    final showBeta = widget.result.isBeta;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, log) in widget.result.logs.indexed) ...[
          if (index > 0) SizedBox(height: sp.sp3),
          _buildLogHead(context, log, showBeta),
          SizedBox(height: sp.sp1),
          Text(log.desc, style: TextStyle(fontSize: 13, color: colors.ink2)),
        ],
      ],
    );
  }

  /// 单个版本的标题行：🏷️ 图标 + 版本号，Beta 结果追加 Beta 徽标。
  Widget _buildLogHead(BuildContext context, UpdateLog log, bool showBeta) {
    final sp = context.cSpacings;
    final colors = context.appColors;
    return Row(
      children: [
        Text(
          '🏷️${log.version}',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colors.ink),
        ),
        if (showBeta) ...[
          SizedBox(width: sp.sp1),
          const AppBetaBadge(),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return CDialogPanel(
      title: l10n.newVersionDialogTitle,
      maxWidth: dialogFormMaxWidth,
      maxHeight: context.screenHeight * dialogMaxHeightRatio,
      body: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(child: SingleChildScrollView(child: _buildLogs(context))),
            if (_types.isNotEmpty) AppUpdateInstallerSelector(types: _types, selectedType: _selectedType),
          ],
        ),
      ),
      actions: [
        if (!widget.result.isBeta) CButton(onPressed: _busy ? null : _ignoreVersion, label: l10n.newVersionDialogSkipText),
        CButton(onPressed: _busy ? null : widget.onClose, label: l10n.dialogCancelText),
        CButton(onPressed: _busy ? null : _download, label: l10n.newVersionDialogOkText),
      ],
    );
  }
}
