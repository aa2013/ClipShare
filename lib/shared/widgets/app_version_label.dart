import 'package:clipshare/shared/models/app/version.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 应用版本号展示：版本文字 + 可选 Beta 徽标。
///
/// 版本文字由调用方传入（已含 `v` 前缀），样式按宿主层级自行指定；
/// 底栏状态条与设置页左栏共用。
class AppVersionLabel extends StatelessWidget {
  const AppVersionLabel({
    super.key,
    required this.version,
    required this.betaInfo,
    this.textStyle,
    this.gap = 4,
  });

  /// 展示的版本文本，形如 `v1.5.5`；为空时不占位。
  final String version;

  /// beta 标记
  final BetaInfo betaInfo;

  /// 版本文字样式；各宿主按自身字号与色阶传入。
  final TextStyle? textStyle;

  /// 版本文字与徽标之间的间距。
  final double gap;

  @override
  Widget build(BuildContext context) {
    if (version.isEmpty) {
      return const SizedBox.shrink();
    }
    final showBeta = betaInfo.enabled;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(showBeta ? betaInfo.name : version, style: textStyle),
        if (showBeta) ...[
          SizedBox(width: gap),
          CTooltip(
            message: betaInfo.code.toString(),
            child: const AppBetaBadge(),
          ),
        ],
      ],
    );
  }
}

/// Beta 徽标：16 高、8 圆角胶囊，品牌色低透明度着色做底，
/// 随舞台背景自适应深浅，有标签轮廓又不显白块；文字用同色系深色。
class AppBetaBadge extends StatelessWidget {
  const AppBetaBadge({super.key});

  /// 胶囊底色的品牌色透明度
  static const double _tintAlpha = 0.14;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final radii = context.cRadii;
    return Container(
      height: 16,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: colors.brand.withValues(alpha: _tintAlpha),
        borderRadius: radii.borderMd,
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          'Beta',
          style: TextStyle(
            fontSize: 11,
            height: 1.0,
            color: colors.brandSoftInk,
          ),
        ),
      ),
    );
  }
}
