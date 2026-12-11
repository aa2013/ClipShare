import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 传输队列行容器：淡色底 + 圆角，承载任务行与文件夹分组行。
/// [onTap] 非空时可点击展开/折叠并带水波纹。
/// 展开后的子行传入 [tinted] = false：去掉淡底与左右内缩，只保留上下留白，
/// 避免嵌套淡底叠成两层面板；此时点击反馈仍在，只是不画底色。
class TransferRowContainer extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;

  /// 是否绘制淡色底与左右内缩；嵌套子行关闭。
  final bool tinted;

  const TransferRowContainer({
    super.key,
    required this.child,
    this.onTap,
    this.tinted = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final radii = context.cRadii;
    final sp = context.cSpacings;
    final padding = EdgeInsets.symmetric(
      horizontal: tinted ? sp.sp3 : 0,
      vertical: sp.sp2,
    );
    if (!tinted && onTap == null) {
      return Padding(padding: padding, child: child);
    }
    return Material(
      type: MaterialType.transparency,
      child: Ink(
        decoration: tinted
            ? BoxDecoration(
                color: colors.ink.withValues(alpha: 0.05),
                borderRadius: radii.borderMd,
              )
            : null,
        child: InkWell(
          borderRadius: radii.borderMd,
          splashColor: colors.ink.withValues(alpha: 0.12),
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
