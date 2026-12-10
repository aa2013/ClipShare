import 'package:clipshare/features/data_cleanup/enums/data_cleanup_category.dart';
import 'package:clipshare/features/data_cleanup/widgets/auto_clean_view.dart';
import 'package:clipshare/features/data_cleanup/widgets/device_records_clean_view.dart';
import 'package:clipshare/features/data_cleanup/widgets/manual_clean_view.dart';
import 'package:clipshare/features/settings/utils/settings_layout.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 宽屏（设置弹窗右栏）下的页面内边距：左右与分区内容区的统一内边距对齐。
final EdgeInsets _widePadding = SettingsLayout.contentPadding.copyWith(
  top: 8,
  bottom: 0,
);

/// 数据清理页面内容：顶部分类切换常驻，下方为当前分类的卡片，内容区独立滚动。
///
/// 宿主须给出有界高度；设备列表联动监听在 DataCleanupPageNotifier.build 内维护。
class DataCleanupPage extends ConsumerStatefulWidget {
  const DataCleanupPage({super.key});

  @override
  ConsumerState<DataCleanupPage> createState() => _DataCleanupPageState();
}

class _DataCleanupPageState extends ConsumerState<DataCleanupPage> {
  DataCleanupCategory _category = .manual;

  @override
  Widget build(BuildContext context) {
    ref.watch(appLocalizationsProvider);
    final sp = context.cSpacings;
    return Padding(
      padding: context.isCompactScreen
          ? EdgeInsets.fromLTRB(sp.sp4, sp.sp3, sp.sp4, 0)
          : _widePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCategorySwitch(),
          SizedBox(height: sp.sp3),
          Expanded(child: _buildCategoryContent()),
        ],
      ),
    );
  }

  /// 分类切换：三段撑满一行，与分区内容等宽。
  Widget _buildCategorySwitch() {
    const categories = DataCleanupCategory.values;
    return CSeg.fromStrings(
      stretch: true,
      selectedIndex: categories.indexOf(_category),
      options: [for (final category in categories) category.label],
      onChanged: (index) => setState(() => _category = categories[index]),
    );
  }

  /// 当前分类的内容，各分类的内容区独立滚动。
  Widget _buildCategoryContent() {
    return switch (_category) {
      .manual => const ManualCleanView(),
      .records => const DeviceRecordsCleanView(),
      .auto => const AutoCleanView(),
    };
  }
}
