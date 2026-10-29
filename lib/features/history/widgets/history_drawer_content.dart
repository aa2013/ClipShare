import 'dart:io';

import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/features/history/pages/preview_page.dart';
import 'package:clipshare/features/history/widgets/card/history_card_content.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/widgets/re-editor/large_text.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_linkify/flutter_linkify.dart';

class HistoryDrawerContentView extends StatefulWidget {
  final History history;
  final bool filePathSelectable;

  const HistoryDrawerContentView({
    super.key,
    required this.history,
    this.filePathSelectable = false,
  });

  @override
  State<StatefulWidget> createState() {
    return _HistoryDrawerContentViewState();
  }
}

class _HistoryDrawerContentViewState extends State<HistoryDrawerContentView> {
  bool hasSelection = false;

  @override
  Widget build(BuildContext context) {
    final showText = widget.history.content;
    if (widget.history.isText || widget.history.isSms) {
      if (showText.length > 10000) {
        return LargeText(
          text: showText,
          readonly: true,
        );
      } else {
        return _buildSelectableLinkify(showText);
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
    return SelectableLinkify(
      textAlign: TextAlign.left,
      text: text,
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
