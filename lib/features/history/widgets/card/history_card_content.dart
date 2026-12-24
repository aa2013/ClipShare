import 'dart:io';

import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/features/history/pages/preview_page.dart';
import 'package:clipshare/features/history/widgets/display_sized_image.dart';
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

  Widget _renderText() {
    String content = '';
    if (history.extracted != null && !showOriginData) {
      content = history.extracted!;
    } else {
      if (history.isNotification) {
        content = history.notificationContent!;
      } else {
        content = history.content;
      }
    }
    content = content.substringMinLen(0, 200);
    return Text(
      content,
      textAlign: TextAlign.left,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _renderImage(BuildContext context) {
    final content = history.content;
    Widget? image;
    if (history.isNotification) {
      if (history.notificationImage != null) {
        image = Image.memory(history.notificationImage!);
      }
      return const SizedBox.shrink();
    } else {
      image = DisplaySizedImage(image: FileImage(File(content)));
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
      return _renderText();
    }
    if (history.isImage || (history.isFile && history.content.isImageFileName)) {
      return _renderImage(context);
    }
    if (history.isFile) {
      Widget text;
      if(filePathSelectable){
        text = CSelectableText(history.content);
      }else{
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
          Expanded(child: _renderText()),
        ],
      );
    }
    return const SizedBox.shrink();
  }
}
