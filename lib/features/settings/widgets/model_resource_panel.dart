import 'dart:io';

import 'package:clipshare/core/extensions/file_extension.dart';
import 'package:clipshare/core/services/model_resource/enums/model_resource_id.dart';
import 'package:clipshare/core/services/model_resource/model_resource_install.dart';
import 'package:clipshare/core/services/model_resource/model_resource_provider.dart';
import 'package:clipshare/core/services/model_resource/model_resource_service.dart';
import 'package:clipshare/core/services/model_resource/models/model_resource_status.dart';
import 'package:clipshare/core/services/ocr/ocr_provider.dart';
import 'package:clipshare/features/history/widgets/copy_icon_button.dart';
import 'package:clipshare/features/segment_words/providers/jieba_segment_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/loading/loading.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const _tag = 'ModelResourcePanel';

/// 状态标签胶囊高度，与 Beta 徽标同档，保证头部两行排布稳定。
const double _tagHeight = 16;

/// 状态检测中占位标签的墨色透明度。
const double _tagPlaceholderAlpha = 0.06;

/// 模型资源折叠面板：头部展示资源名称与状态标签，展开后展示目录、必需文件与操作按钮。
///
/// 面板只负责展示与操作入口，状态由 [modelResourceStatusProvider] 统一检查。
class ModelResourcePanel extends ConsumerStatefulWidget {
  final ModelResourceId resource;

  const ModelResourcePanel({
    super.key,
    required this.resource,
  });

  @override
  ConsumerState<ModelResourcePanel> createState() => _ModelResourcePanelState();
}

class _ModelResourcePanelState extends ConsumerState<ModelResourcePanel> {
  bool _open = false;
  bool _busy = false;

  ModelResourceService get _resourceService => ref.read(modelResourceServiceProvider);

  /// 刷新资源状态：重新检查文件并刷新状态提供者。
  Future<void> _refreshStatus() async {
    final _ = await ref.refresh(modelResourceStatusProvider(widget.resource).future);
  }

  /// 资源文件变更后重置对应服务已加载的模型，避免继续使用旧文件。
  Future<void> _resetLoadedResource() async {
    switch (widget.resource) {
      case .jieba:
        ref.read(jiebaSegmentServiceProvider).reset();
      case .ppocr:
        await ref.read(ocrServiceProvider).reset();
    }
  }

  /// 打开资源目录：目录不存在时先创建。
  Future<void> _openDir(String dirPath) async {
    final opened = await Directory(dirPath).openPath();
    if (!opened && mounted) {
      toast.error(context, l10n.openFailed);
    }
  }

  /// 复制资源目录路径到剪贴板。
  Future<void> _copyPath(String dirPath) async {
    await Clipboard.setData(ClipboardData(text: dirPath));
    if (mounted) {
      toast.success(context, l10n.copyPathSuccess);
    }
  }

  /// 下载并安装资源压缩包；安装成功后重置已加载的模型并刷新状态。
  Future<void> _install() async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      final installed = await downloadAndInstallModelResource(context, ref, widget.resource);
      if (!installed) {
        return;
      }
      await _resetLoadedResource();
      await _refreshStatus();
      if (mounted) {
        toast.success(context, l10n.modelResourceInstallSuccess);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  /// 从本地选择必需文件并导入到资源目录。
  Future<void> _importLocal() async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      final files = await FilePicker.pickFiles();
      if (files.isEmpty) {
        return;
      }
      final imported = await _resourceService.importFiles(widget.resource, files);
      if (imported == 0) {
        if (mounted) {
          toast.warn(context, l10n.modelResourceImportNoMatch);
        }
        return;
      }
      await _resetLoadedResource();
      await _refreshStatus();
      if (mounted) {
        toast.success(context, l10n.modelResourceInstallSuccess);
      }
    } catch (err, stack) {
      logger.error(_tag, err, stack);
      if (mounted) {
        toast.error(context, l10n.importFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  /// 清除资源已安装的文件；确认后执行并刷新状态。
  Future<void> _clear(ModelResourceStatus status) async {
    if (_busy) {
      return;
    }
    final title = widget.resource.title;
    final dialog = await dialogManager.tips(
      context,
      text: l10n.modelResourceClearConfirm(title),
      actions: DialogActions(
        cancel: const DialogAction(),
        confirm: DialogAction(
          onPressed: () async {
            final success = await _resourceService.removeFiles(widget.resource);
            if (!mounted) {
              return;
            }
            if (success) {
              await _resetLoadedResource();
              await _refreshStatus();
              if (mounted) {
                toast.success(context, l10n.clearSuccess);
              }
            } else {
              toast.error(context, l10n.clearFailed);
            }
          },
        ),
      ),
    );
    await dialog?.future;
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.cSpacings;
    final radii = context.cRadii;
    final statusAsync = ref.watch(modelResourceStatusProvider(widget.resource));
    final status = statusAsync.value;
    final installed = status?.installed ?? false;
    final title = widget.resource.title;
    // 折叠头只提供水平内边距，两行标题的上下留白由标题自身承担。
    final header = Padding(
      padding: EdgeInsets.symmetric(vertical: sp.sp2),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: context.appColors.ink,
                  ),
                ),
                SizedBox(height: sp.sp1),
                _buildStatusTag(context, statusAsync, installed),
              ],
            ),
          ),
        ],
      ),
    );
    return CCard(
      tone: .glass,
      customPadding: EdgeInsets.all(sp.sp3),
      borderRadius: radii.borderLg,
      child: CFold(
        open: _open,
        onChanged: (open) => setState(() => _open = open),
        title: header,
        child: Padding(
          padding: EdgeInsets.only(top: sp.sp2),
          child: _buildBody(context, status),
        ),
      ),
    );
  }

  /// 状态标签：检测中显示占位，检测完成按安装状态展示已安装/未安装。
  ///
  /// 胶囊标签宽度贴合文字，不被父级 Column 拉伸。
  Widget _buildStatusTag(BuildContext context, AsyncValue<ModelResourceStatus> statusAsync, bool installed) {
    final colors = context.appColors;
    final radii = context.cRadii;
    final sp = context.cSpacings;
    late final String text;
    late final Color bgColor;
    late final Color fgColor;
    if (statusAsync.isLoading && !statusAsync.hasValue) {
      text = l10n.modelResourceChecking;
      bgColor = colors.ink.withValues(alpha: _tagPlaceholderAlpha);
      fgColor = colors.muted;
    } else if (installed) {
      text = l10n.modelResourceInstalled;
      bgColor = colors.successSoft;
      fgColor = colors.success;
    } else {
      text = l10n.modelResourceNotInstalled;
      bgColor = colors.warningSoft;
      fgColor = colors.warning;
    }
    return Container(
      height: _tagHeight,
      padding: EdgeInsets.symmetric(horizontal: sp.sp2),
      decoration: BoxDecoration(color: bgColor, borderRadius: radii.borderFull),
      child: Center(
        widthFactor: 1,
        child: Text(
          text,
          maxLines: 1,
          style: context.textTheme.labelSmall?.copyWith(
            color: fgColor,
            fontWeight: FontWeight.w500,
            height: CTextTheme.lhTight,
          ),
        ),
      ),
    );
  }

  /// 展开内容：资源说明、目录行、必需文件列表与操作按钮。
  Widget _buildBody(BuildContext context, ModelResourceStatus? status) {
    final sp = context.cSpacings;
    if (status == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(child: Loading()),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.resource.description,
          style: context.textTheme.bodySmall?.copyWith(height: CTextTheme.lhSnug),
        ),
        SizedBox(height: sp.sp2),
        _buildPathRow(context, status.dirPath),
        SizedBox(height: sp.sp2),
        for (final file in status.files) ...[
          _buildFileRow(context, file),
          if (file != status.files.last) SizedBox(height: sp.sp1),
        ],
        if (widget.resource.notice case final notice?) ...[
          SizedBox(height: sp.sp2),
          _buildNotice(context, notice),
        ],
        SizedBox(height: sp.sp3),
        Wrap(
          spacing: sp.sp2,
          runSpacing: sp.sp2,
          children: [
            if (widget.resource.downloadUrl != null)
              CButton(
                size: .sm,
                onPressed: _busy ? null : _install,
                label: l10n.modelResourceDownloadInstall,
              ),
            CButton(
              size: .sm,
              tone: CButtonTone.plain,
              onPressed: _busy ? null : _importLocal,
              label: l10n.modelResourceImportLocal,
            ),
            if (widget.resource.manualDownloadUrl case final manualUrl?)
              CButton(
                size: .sm,
                tone: CButtonTone.plain,
                onPressed: _busy ? null : () => manualUrl.askOpenUrl(context),
                label: l10n.modelResourceManualDownload,
              ),
            CButton(
              size: .sm,
              tone: CButtonTone.plain,
              onPressed: _busy ? null : _refreshStatus,
              label: l10n.modelResourceRecheck,
            ),
            if (status.files.any((file) => file.exists))
              CButton(
                size: .sm,
                tone: CButtonTone.danger,
                onPressed: _busy ? null : () => _clear(status),
                label: l10n.modelResourceClear,
              ),
          ],
        ),
      ],
    );
  }

  /// 资源提示块：以浅色底说明模型选择与资源代价。
  Widget _buildNotice(BuildContext context, String notice) {
    final sp = context.cSpacings;
    final colors = context.appColors;
    final radii = context.cRadii;
    return Container(
      padding: EdgeInsets.all(sp.sp2),
      decoration: BoxDecoration(color: colors.infoSoft, borderRadius: radii.borderSm),
      child: Text(
        notice,
        style: context.textTheme.bodySmall?.copyWith(color: colors.ink2, height: CTextTheme.lhSnug),
      ),
    );
  }

  /// 目录行：安装路径标签 + 复制按钮 + 可点击路径文本，点击路径打开目录。
  Widget _buildPathRow(BuildContext context, String dirPath) {
    final sp = context.cSpacings;
    final colors = context.appColors;
    return Row(
      children: [
        Text(
          l10n.modelResourceInstallPath,
          style: context.textTheme.bodySmall?.copyWith(color: colors.muted, height: CTextTheme.lhSnug),
        ),
        SizedBox(width: sp.sp1),
        CopyIconButton(
          onClick: () => _copyPath(dirPath),
          tooltip: l10n.copyPath,
          size: .xs,
        ),
        SizedBox(width: sp.sp1),
        Expanded(
          child: CTooltip(
            message: l10n.openFolder,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _openDir(dirPath),
              child: Text(
                dirPath,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textTheme.bodySmall?.copyWith(
                  color: colors.brand,
                  height: CTextTheme.lhSnug,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// 必需文件行：文件名 + 大小；缺失时显示缺失标签。
  Widget _buildFileRow(BuildContext context, ModelResourceFileStatus file) {
    final colors = context.appColors;
    return Row(
      children: [
        Expanded(
          child: Text(
            file.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.bodySmall?.copyWith(height: CTextTheme.lhSnug),
          ),
        ),
        if (file.exists)
          Text(
            file.size.sizeStr,
            style: context.textTheme.bodySmall?.copyWith(color: colors.muted, height: CTextTheme.lhSnug),
          )
        else
          Text(
            l10n.modelResourceFileMissing,
            style: context.textTheme.bodySmall?.copyWith(color: colors.danger, height: CTextTheme.lhSnug),
          ),
      ],
    );
  }
}
