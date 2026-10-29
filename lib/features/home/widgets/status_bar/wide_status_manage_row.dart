import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';

/// 弹层底部入口：分割线 + 「管理设备」+ 右箭头，点击带水波纹、悬停变色。
class WideStatusManageRow extends StatefulWidget {
  final VoidCallback? onTap;

  const WideStatusManageRow({super.key, this.onTap});

  @override
  State<WideStatusManageRow> createState() => _WideStatusManageRowState();
}

class _WideStatusManageRowState extends State<WideStatusManageRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    final radii = context.cRadii;
    final foreground = _hovered ? colors.brand : colors.muted;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 分割线独立于可点行，避免悬浮底色和分割线粘连。
        Padding(
          padding: EdgeInsets.only(top: sp.sp1),
          child: Container(height: 1, color: colors.line),
        ),
        Padding(
          padding: EdgeInsets.only(top: sp.sp1),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: radii.borderSm,
              onTap: widget.onTap,
              hoverColor: colors.stateHover,
              splashColor: colors.ink.withValues(alpha: 0.10),
              onHover: (value) => setState(() => _hovered = value),
              child: Padding(
                padding: EdgeInsets.fromLTRB(sp.sp2, sp.sp2, sp.sp2, sp.sp1),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.manageDevices,
                        style: TextStyle(fontSize: 11, color: foreground),
                      ),
                    ),
                    Icon(Icons.chevron_right, size: 14, color: foreground),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
