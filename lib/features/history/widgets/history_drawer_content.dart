import 'dart:io';

import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/core/extensions/file_extension.dart';
import 'package:clipshare/features/history/pages/preview_page.dart';
import 'package:clipshare/features/history/widgets/card/history_card_content.dart';
import 'package:clipshare/features/history/widgets/display_sized_image.dart';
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

  /// 是否由视图自身滚动。
  ///
  /// 关闭后直接返回正文，供外层已有滚动容器的场景使用；大文本始终由组件自身
  /// 滚动，需要有界高度，不受该开关影响。
  final bool scrollable;

  /// 文本超过该长度时改用支持查找与分块加载的大文本组件。
  static const largeTextThreshold = 10000;

  /// 文本是否需要以自带滚动的大文本组件展示。
  static bool isLargeText(History history) {
    if (!history.isText && !history.isSms) {
      return false;
    }
    return history.content.length > largeTextThreshold;
  }

  const HistoryDrawerContentView({
    super.key,
    required this.history,
    this.filePathSelectable = false,
    this.detailMode = false,
    this.scrollable = true,
  });

  @override
  State<StatefulWidget> createState() {
    return _HistoryDrawerContentViewState();
  }
}

class _HistoryDrawerContentViewState extends State<HistoryDrawerContentView> {
  @override
  Widget build(BuildContext context) {
    final history = widget.history;
    if (HistoryDrawerContentView.isLargeText(history)) {
      return LargeText(text: history.content, readonly: true);
    }
    final body = _buildBody(history);
    if (!widget.scrollable) {
      return body;
    }
    return SingleChildScrollView(child: body);
  }

  /// 不含滚动容器的正文，按记录类型渲染。
  Widget _buildBody(History history) {
    if (history.isText || history.isSms) {
      return _buildSelectableLinkify(history.content);
    }
    if (history.isImage) {
      return LayoutBuilder(
        builder: (context, constraints) => _buildImage(constraints.maxWidth),
      );
    }
    if (history.isFile) {
      final isImageFile = history.content.isImageFileName;
      if (widget.detailMode && !isImageFile) {
        return _buildFileDetail();
      }
      return HistoryCardContent(
        history: history,
        filePathSelectable: widget.filePathSelectable,
      );
    }
    if (history.isNotification) {
      return LayoutBuilder(
        builder: (context, constraints) {
          return Column(
            children: [
              _buildSelectableLinkify(history.notificationContent!),
              _buildImage(constraints.maxWidth),
            ],
          );
        },
      );
    }
    return const SizedBox.shrink();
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
    return Row(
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
    );
  }

  /// 按抽屉宽度展示图片或通知图标，点击进入全尺寸预览。
  Widget _buildImage(double maxWidth) {
    final history = widget.history;
    final notificationImage = history.notificationImage;
    if (!history.isImage && notificationImage == null) {
      return const SizedBox.shrink();
    }
    final ImageProvider<Object> image = history.isImage
        ? FileImage(File(history.content))
        : MemoryImage(notificationImage!);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: InkWell(
        child: DisplaySizedImage(image: image, width: maxWidth, fit: BoxFit.contain),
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
