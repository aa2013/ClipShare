import 'package:clipshare/features/logs/widgets/log_list_view.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/widgets/app_bar_back_button.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 日志列表页，小屏使用 CAppBar，大屏嵌入卡片布局。
class LogPage extends ConsumerWidget {
  const LogPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showAppBar = context.isCompactScreen;
    final content = LogListView(
      showHeader: !showAppBar,
    );
    if (showAppBar) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: CAppBar(
          leading: const AppBarBackButton(),
          icon: const Icon(Icons.bug_report_outlined),
          title: l10n.logPageAppBarTitle,
          trailing: const LogClearButton(),
        ),
        body: SafeArea(child: content),
      );
    }
    return Card(
      color: context.scaffoldBackgroundColor,
      elevation: 0,
      margin: const EdgeInsets.all(8),
      child: content,
    );
  }
}
