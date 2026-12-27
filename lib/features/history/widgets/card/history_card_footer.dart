import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

///历史记录中的卡片显示的额外信息部分，如时间，大小等
class HistoryCardFooter extends StatefulWidget {
  final History history;

  /// 当前展示内容是否来自临时脚本结果。
  final bool temporary;

  const HistoryCardFooter({
    super.key,
    required this.history,
    this.temporary = false,
  });

  @override
  State<StatefulWidget> createState() {
    return _HistoryCardFooterState();
  }
}

class _HistoryCardFooterState extends State<HistoryCardFooter> {
  bool _showSimpleTime = true;

  @override
  Widget build(BuildContext context) {
    return DefaultTextStyle.merge(
      style: TextStyle(
        fontSize: 11.5,
        height: 1.2,
        color: context.appColors.muted,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            widget.history.top ? const Icon(Icons.push_pin, size: 14) : const SizedBox.shrink(),
            widget.history.sync
                ? const SizedBox.shrink()
                : const Icon(
                    Icons.sync,
                    size: 14,
                    color: Colors.red,
                  ),
            GestureDetector(
              child: Text(
                _showSimpleTime ? widget.history.timeStr : widget.history.time.substring(0, 19),
              ),
              onTap: () {
                setState(() {
                  _showSimpleTime = !_showSimpleTime;
                });
              },
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 10),
            ),
            Text(widget.history.sizeText),
            if (widget.temporary) ...[
              const SizedBox(width: 5),
              CTooltip(
                message: l10n.scriptTemporaryTooltip,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: context.appColors.brandSoft,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    l10n.scriptTemporaryTag,
                    style: TextStyle(
                      fontSize: 10,
                      height: 1.2,
                      color: context.appColors.brandSoftInk,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
