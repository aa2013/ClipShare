import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/core/extensions/history_data_extension.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/features/history/widgets/copy_icon_button.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/utils/consumer_wrapper.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app_icon.dart';
import 'history_card_select_mark.dart';
import 'history_tag_row.dart';

///历史记录中的卡片显示的额外信息部分，如时间，大小等
class HistoryCardHeader extends ConsumerWidget {
  final History history;
  final bool showOriginData;

  /// 是否处于多选模式：多选时右侧操作钮让位勾选标记。
  final bool selectMode;

  /// 当前卡片是否已选中，仅在多选模式下有意义。
  final bool selected;
  final VoidCallback? onOriginButtonClicked;

  /// 搜索态定位按钮回调；为空时不展示定位入口。
  final VoidCallback? onLocatePressed;

  /// 定位态返回搜索结果按钮回调；为空时不展示返回图标。
  final VoidCallback? onReturnPressed;

  /// 定位/返回按钮的稳定锚点 key，供涟漪圆心测量。
  final GlobalKey? actionAnchorKey;

  const HistoryCardHeader({
    super.key,
    required this.history,
    this.showOriginData = false,
    this.selectMode = false,
    this.selected = false,
    this.onOriginButtonClicked,
    this.onLocatePressed,
    this.onReturnPressed,
    this.actionAnchorKey,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        //剪贴板来源
        if (history.source != null)
          Container(
            margin: const EdgeInsets.only(right: 5),
            child: AppIcon(appId: history.source!),
          ),
        //来源设备
        CChip(
          leading: const Icon(Icons.devices_rounded),
          selected: true,
          child: consumerWrapper((context, ref) => _buildDeviceChip(history, context, ref)),
        ),
        //标签
        Expanded(
          child: ClipRRect(
            child: consumerWrapper((context, ref) => _buildTagsRow(history, context, ref)),
          ),
        ),
        //多选态：勾选标记占右侧操作钮位
        if (selectMode)
          HistoryCardSelectMark(selected: selected)
        else ...[
          if (onReturnPressed != null)
            CIconButton(
              key: actionAnchorKey,
              tooltip: l10n.historyReturnToSearch,
              size: .sm,
              onPressed: onReturnPressed,
              icon: const Icon(
                Icons.arrow_back_rounded,
                size: 16,
                color: Colors.blueGrey,
              ),
            )
          else if (onLocatePressed != null)
            CIconButton(
              key: actionAnchorKey,
              tooltip: l10n.historyLocateAction,
              size: .sm,
              onPressed: onLocatePressed,
              icon: const Icon(
                Icons.my_location_rounded,
                size: 16,
                color: Colors.blueGrey,
              ),
            ),
          if (history.extracted != null)
            CIconButton(
              tooltip: showOriginData ? l10n.displayExtractedContent : l10n.displayOriginContent,
              size: .sm,
              onPressed: onOriginButtonClicked,
              icon: Icon(
                showOriginData ? Icons.zoom_in_map : Icons.zoom_out_map,
                size: 16,
                color: Colors.blueGrey,
              ),
            ),
          if (history.canCopy)
            CopyIconButton(
              onClick: () {
                history.copyContent(
                  context: context,
                  showFeedback: true,
                );
              },
            ),
        ],
      ],
    );
  }
}

Widget _buildDeviceChip(History history, BuildContext context, WidgetRef ref) {
  final deviceState = ref.watch(deviceProvider);
  final devId = history.devId;
  final devName = deviceState.requireValue.getStoredName(devId);
  return Text(
    devName ?? unknownDeviceName,
    style: const TextStyle(fontSize: 12),
  );
}

Widget _buildTagsRow(History history, BuildContext context, WidgetRef ref) {
  ref.watch(tagProvider);
  return HistoryTagRow(hisId: history.id);
}
