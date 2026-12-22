import 'dart:io';

import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/widgets/app_bar_back_button.dart';
import 'package:clipshare/shared/widgets/base/sub_page_header.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:material_ui/material_ui.dart';

/// 更新日志页：渲染随包分发的当前平台 Markdown 更新日志
class UpdateLogPage extends StatelessWidget {
  /// 是否作为设置弹窗内二级页展示：由二级页头承担标题与返回，内容不带外层卡片。
  final bool embedded;

  const UpdateLogPage({
    super.key,
    this.embedded = false,
  });

  /// 更新日志资产路径前缀。
  static const updateLogAssetPrefix = 'assets/md/updateLogs-';

  /// 资产路径中的平台名：IOS/MacOS 保持资产文件名的大小写，其余平台首字母大写。
  static String get platformName {
    if (isIOS) {
      return 'IOS';
    }
    if (isMacOS) {
      return 'MacOS';
    }
    //windows -> Windows, linux -> Linux
    return Platform.operatingSystem.upperFirst;
  }

  @override
  Widget build(BuildContext context) {
    final showAppBar = context.isCompactScreen;
    final content = FutureBuilder(
      future: rootBundle.loadString('$updateLogAssetPrefix$platformName.md'),
      builder: (context, v) {
        return Markdown(
          data: v.data ?? l10n.failedToReadUpdateLog,
          selectable: true,
        );
      },
    );
    if (embedded) {
      return Column(
        children: [
          SubPageHeader(title: l10n.updateLogPageAppBarTitle),
          Expanded(child: content),
        ],
      );
    }
    if (showAppBar) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: CAppBar(
          leading: const AppBarBackButton(),
          icon: const Icon(Icons.update),
          title: l10n.updateLogPageAppBarTitle,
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
