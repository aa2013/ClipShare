import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

class CopyIconButton extends StatefulWidget {
  final VoidCallback onClick;
  final String? tooltip;

  /// 按钮尺寸预设；默认 sm，行内紧凑场景可传 xs 与说明按钮对齐。
  final CIconButtonSize size;

  /// 非 xs 尺寸下保持原有图标大小，xs 由 IconTheme 按平台预设解析。
  static const double _defaultIconSize = 16;

  const CopyIconButton({
    super.key,
    required this.onClick,
    this.tooltip,
    this.size = .sm,
  });

  @override
  State<StatefulWidget> createState() => _CopyIconButtonState();
}

class _CopyIconButtonState extends State<CopyIconButton> {
  bool copy = false;

  @override
  Widget build(BuildContext context) {
    return CIconButton(
      tooltip: widget.tooltip ?? l10n.copyContent,
      size: widget.size,
      icon: Icon(
        copy ? Icons.check : Icons.copy,
        color: Colors.blueGrey,
        size: widget.size == .xs ? null : CopyIconButton._defaultIconSize,
      ),
      onPressed: () async {
        if (copy) {
          return;
        }
        widget.onClick();
        setState(() {
          copy = true;
        });
        await Future.delayed(300.ms);
        setState(() {
          copy = false;
        });
      },
    );
  }
}
