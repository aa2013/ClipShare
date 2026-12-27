import 'dart:io';

import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/features/history/pages/preview_page.dart';
import 'package:clipshare/features/history/widgets/display_sized_image.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/routing/app_routes.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// 历史卡片图片预览参数：弹窗中仅查看单张，文件记录始终按单张处理。
({bool onlyView, bool single}) historyImagePreviewParams({
  required bool popup,
  required bool isFile,
}) {
  return (onlyView: popup, single: popup || isFile);
}

///历史记录中的卡片显示的内容
class HistoryCardContent extends StatelessWidget {
  final History history;
  final bool showOriginData;
  final bool filePathSelectable;

  const HistoryCardContent({
    super.key,
    required this.history,
    this.showOriginData = false,
    this.filePathSelectable = false,
  });

  Widget _renderText(BuildContext context) {
    final String rawContent;
    if (history.extracted != null && !showOriginData) {
      rawContent = history.extracted!;
    } else if (history.isNotification) {
      rawContent = history.notificationContent ?? '';
    } else {
      rawContent = history.content;
    }
    final content = rawContent.substringMinLen(0, 200);
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final fontSize = DefaultTextStyle.of(context).style.fontSize ?? 14.0;
        final lineHeight = fontSize * 1.25 * textScale;
        final effectiveMaxLines = constraints.hasBoundedHeight
            ? (constraints.maxHeight / lineHeight).floor().clamp(1, 2)
            : 2;
        return Text(
          content,
          textAlign: TextAlign.left,
          maxLines: effectiveMaxLines,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: fontSize, height: 1.25),
        );
      },
    );
  }

  Widget _buildImageErrorPlaceholder(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: context.appColors.ink.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.broken_image_outlined,
            size: 18,
            color: context.appColors.muted,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              l10n.imageLoadFailed,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: context.appColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _renderImage(BuildContext context) {
    final content = history.content;
    final Widget image;
    if (history.isNotification) {
      final notificationImage = history.notificationImage;
      if (notificationImage == null) {
        return const SizedBox.shrink();
      }
      image = ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 48, maxHeight: 48),
        child: Image.memory(
          notificationImage,
          fit: BoxFit.contain,
          gaplessPlayback: true,
          errorBuilder: (ctx, _, _) => _buildImageErrorPlaceholder(ctx),
        ),
      );
    } else {
      image = DisplaySizedImage(
        image: FileImage(File(content)),
        errorBuilder: (ctx, _, _) => _buildImageErrorPlaceholder(ctx),
      );
    }
    return MouseRegion(
      cursor: isMobile ? SystemMouseCursors.click : MouseCursor.defer,
      child: InkWell(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: image,
        ),
        onTap: () {
          final preview = historyImagePreviewParams(
            popup: !context.isMainWindow,
            isFile: history.isFile,
          );
          context.pushNamed(
            AppRoutes.imagePreview.name,
            extra: PreviewRouteArgs(
              history: history,
              onlyView: preview.onlyView,
              single: preview.single,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (history.isText || history.isSms) {
      return _renderText(context);
    }
    if (history.isImage || (history.isFile && history.content.isImageFileName)) {
      return _renderImage(context);
    }
    if (history.isFile) {
      Widget text;
      if (filePathSelectable) {
        text = CSelectableText(history.content);
      } else {
        text = Text(history.content);
      }
      return Row(
        children: [
          const Icon(
            Icons.file_present_outlined,
            color: Colors.blue,
          ),
          const SizedBox(width: 5),
          Expanded(child: text),
        ],
      );
    }
    if (history.isNotification) {
      return Row(
        children: [
          _renderImage(context),
          Expanded(child: _renderText(context)),
        ],
      );
    }
    return const SizedBox.shrink();
  }
}
