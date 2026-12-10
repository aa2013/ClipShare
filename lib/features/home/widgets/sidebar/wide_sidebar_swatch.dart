import 'package:material_ui/material_ui.dart';

/// 快捷栏折叠态色块。
class WideSidebarSwatch extends StatelessWidget {
  const WideSidebarSwatch({
    super.key,
    required this.color,
  });

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}