import 'dart:io';

import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/core/extensions/file_extension.dart';
import 'package:clipshare/features/history/pages/preview_page.dart';
import 'package:clipshare/features/history/widgets/card/history_card_content.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/widgets/re-editor/large_text.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_linkify/flutter_linkify.dart';

class HistoryDrawerContentView extends StatefulWidget {
  final History history;
  final bool filePathSelectable;

  /// 详情抽屉模式：文件内容按“文件名 + 路径”分层展示。
  final bool detailMode;

  const HistoryDrawerContentView({
    super.key,
    required this.history,
    this.filePathSelectable = false,
    this.detailMode = false,
  });

  @override
  State<StatefulWidget> createState() {
    return _HistoryDrawerContentViewState();
  }
}

class _HistoryDrawerContentViewState extends State<HistoryDrawerContentView> {
  /// 超过该长度改用支持查找与分块加载的大文本组件。
  static const _largeTextThreshold = 10000;

  bool hasSelection = false;

  @override
  Widget build(BuildContext context) {
    final showText = widget.history.content;
    if (widget.history.isText || widget.history.isSms) {
      if (showText.length > _largeTextThreshold) {
        return LargeText(
          text: showText,
          readonly: true,
        );
      } else {
        return SingleChildScrollView(
          child: _buildSelectableLinkify(showText),
        );
      }
    } else if (widget.history.isImage) {
      return LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: _buildImage(constraints.maxWidth),
          );
        },
      );
    } else if (widget.history.isFile) {
      final isImageFile = widget.history.content.isImageFileName;
      if (widget.detailMode && !isImageFile) {
        return _buildFileDetail();
      }
      return HistoryCardContent(
        history: widget.history,
        filePathSelectable: widget.filePathSelectable,
      );
    } else if (widget.history.isNotification) {
      return LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: Column(
              children: [
                _buildSelectableLinkify(widget.history.notificationContent!),
                _buildImage(constraints.maxWidth),
              ],
            ),
          );
        },
      );
    } else {
      return const SizedBox.shrink();
    }
  }

  Widget _buildSelectableLinkify(String text) {
    final theme = context.currentTheme;
    final colors = context.appColors;
    return SelectableLinkify(
      textAlign: TextAlign.left,
      text: text,
      style: theme.textTheme.bodyMedium?.copyWith(color: colors.ink),
      options: const LinkifyOptions(humanize: false),
      linkStyle: const TextStyle(
        decoration: TextDecoration.none,
      ),
      onOpen: (link) async {
        if (!isDesktop) {
          link.url.askOpenUrl(context);
        } else {
          link.url.openUrl();
        }
      },
      onSelectionChanged:
          (TextSelection selection, SelectionChangedCause? cause) {
        hasSelection = selection.extentOffset != selection.baseOffset;
      },
      contextMenuBuilder: (toolbarContext, editableTextState) {
        if (isDesktop) {
          final anchor = editableTextState.contextMenuAnchors.primaryAnchor;
          final entries = [
            if (hasSelection)
              CMenuEntry.item(
                label: l10n.copyContent,
                icon: const Icon(Icons.copy),
                onTap: () {
                  editableTextState.copySelection(
                    SelectionChangedCause.toolbar,
                  );
                },
              ),
            CMenuEntry.item(
              label: l10n.selectAll,
              icon: const Icon(Icons.select_all),
              onTap: () {
                editableTextState.selectAll(
                  SelectionChangedCause.toolbar,
                );
              },
            ),
          ];
          // 框架同步取用本 builder 的返回值，UI 库菜单依赖 Overlay 异步弹出：
          // 这里先返回空占位，帧末再收回框架工具栏并打开自定义菜单。
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) {
              return;
            }
            // 用 State 上下文而不是 builder 上下文：工具栏随后会被收回，
            // builder 上下文可能随之失效。
            CContextMenuPanel.show(
              context,
              globalPosition: anchor,
              entries: entries,
            );
            editableTextState.hideToolbar();
          });
          return const SizedBox.shrink();
        }
        return AdaptiveTextSelectionToolbar.buttonItems(
          anchors: editableTextState.contextMenuAnchors,
          buttonItems: <ContextMenuButtonItem>[
            ContextMenuButtonItem(
              onPressed: () {
                editableTextState.copySelection(
                  SelectionChangedCause.toolbar,
                );
              },
              type: ContextMenuButtonType.copy,
            ),
            ContextMenuButtonItem(
              onPressed: () {
                editableTextState.selectAll(
                  SelectionChangedCause.toolbar,
                );
              },
              type: ContextMenuButtonType.selectAll,
            ),
          ],
        );
      },
    );
  }

  /// 文件详情：文件名与完整路径分层展示，路径保持可选中复制。
  Widget _buildFileDetail() {
    final theme = context.currentTheme;
    final colors = context.appColors;
    final sp = context.cSpacings;
    final path = widget.history.content;
    final name = File(path).fileName;
    final pathStyle = theme.textTheme.bodySmall?.copyWith(
      fontFamily: 'monospace',
      color: colors.muted,
    );
    final Widget pathText = widget.filePathSelectable
        ? SelectableText(path, style: pathStyle)
        : Text(path, style: pathStyle);
    return SingleChildScrollView(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: sp.sp1 / 2),
            child: Icon(
              Icons.folder_outlined,
              size: 20,
              color: colors.muted,
            ),
          ),
          SizedBox(width: sp.sp2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                pathText,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImage(double maxWidth) {
    Widget image;
    if (widget.history.isImage) {
      image = Image.file(
        File(widget.history.content),
        fit: BoxFit.contain,
        width: maxWidth,
      );
    } else {
      if (widget.history.notificationImage == null) {
        return const SizedBox.shrink();
      }
      image = Image.memory(
        widget.history.notificationImage!,
        fit: BoxFit.contain,
        width: maxWidth,
      );
    }
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: InkWell(
        child: image,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PreviewPage(
                history: widget.history,
              ),
            ),
          );
        },
      ),
    );
  }

}
