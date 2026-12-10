import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

class EnvironmentStatusCard extends StatelessWidget {
  final GestureTapCallback? onTap;
  final Widget icon;
  final Color? backgroundColor;
  final Widget tipContent;
  final Widget tipDesc;
  final Widget? action;

  const EnvironmentStatusCard({
    super.key,
    this.onTap,
    required this.icon,
    this.backgroundColor,
    required this.tipContent,
    required this.tipDesc,
    this.action,
  });

  double get edgeInset => 8;

  final double height = 80;

  @override
  Widget build(BuildContext context) {
    // 环境状态卡与设置分组统一使用玻璃底色，状态色仅覆盖玻璃底。
    return Padding(
      padding: EdgeInsets.symmetric(vertical: edgeInset),
      child: CCard(
        tone: .glass,
        color: backgroundColor,
        customPadding: EdgeInsets.all(edgeInset),
        borderRadius: context.cRadii.borderLg,
        onTap: onTap ?? () {},
        child: SizedBox(
          height: height,
          child: Row(
            children: [
              SizedBox(
                width: height,
                child: icon,
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    tipContent,
                    tipDesc,
                  ],
                ),
              ),
              action ?? const SizedBox.shrink(),
            ],
          ),
        ),
      ),
    );
  }
}
