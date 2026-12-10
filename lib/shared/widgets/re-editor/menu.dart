import 'dart:async';

import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';

class ContextMenuItemWidget extends PopupMenuItem<void> implements PreferredSizeWidget {
  ContextMenuItemWidget({
    super.key,
    required String text,
    required VoidCallback super.onTap,
  }) : super(
          child: Text(text),
        );

  @override
  Size get preferredSize => const Size(150, 25);
}

class ContextMenuControllerImpl implements SelectionToolbarController {
  const ContextMenuControllerImpl();

  @override
  void hide(BuildContext context) {}

  @override
  Future<void> show({
    required BuildContext context,
    required CodeLineEditingController controller,
    required TextSelectionToolbarAnchors anchors,
    Rect? renderRect,
    required LayerLink layerLink,
    required ValueNotifier<bool> visibility,
  }) async {
    final selection = controller.selection;
    // 面板自行处理 Overlay 偏移与边缘反向展开，锚点直接取选区终点。
    await CContextMenuPanel.show(
      context,
      globalPosition: anchors.secondaryAnchor ?? anchors.primaryAnchor,
      entries: [
        if (selection.extentOffset != selection.baseOffset)
          CMenuEntry.item(
            label: l10n.copyContent,
            icon: const Icon(Icons.copy),
            onTap: () async {
              await controller.copy();
            },
          ),
        CMenuEntry.item(
          label: l10n.selectAll,
          icon: const Icon(Icons.select_all),
          onTap: () {
            controller.selectAll();
          },
        ),
      ],
    );
    unawaited(Future.delayed(100.ms, () {
      controller.selection = selection;
    }));
  }
}
