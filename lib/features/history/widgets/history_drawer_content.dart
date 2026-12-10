import 'dart:io';

import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/core/extensions/file_extension.dart';
import 'package:clipshare/features/history/pages/preview_page.dart';
import 'package:clipshare/features/history/widgets/card/history_card_content.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/widgets/re-editor/large_text.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_linkify/flutter_linkify.dart';
import 'package:material_ui/material_ui.dart';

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
      contextMenuBuilder: buildCTextContextMenu,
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
        ? CSelectableText(path, style: pathStyle)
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
