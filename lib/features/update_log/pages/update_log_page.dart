import 'dart:io';

import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/features/update_log/utils/update_log_parser.dart';
import 'package:clipshare/features/update_log/widgets/update_log_release_list.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/widgets/app_bar_back_button.dart';
import 'package:clipshare/shared/widgets/base/sub_page_header.dart';
import 'package:clipshare/shared/widgets/loading/loading.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 更新日志页：按当前界面语言与平台加载随包分发的更新日志。
class UpdateLogPage extends ConsumerWidget {
  /// 是否作为设置弹窗内二级页展示：由二级页头承担标题与返回，内容不带外层卡片。
  final bool embedded;

  const UpdateLogPage({
    super.key,
    this.embedded = false,
  });

  /// 更新日志资产目录前缀。
  static const releaseLogAssetPrefix = 'assets/releaseLogs';

  /// 语言目录名。
  static const zhLanguageDir = 'zh';
  static const enLanguageDir = 'en';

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

  /// 按界面语言与平台返回资产路径；英文优先，中文兜底。
  static String assetPath(Locale locale) {
    final languageDir = locale.languageCode.toLowerCase() == 'zh' ? zhLanguageDir : enLanguageDir;
    return '$releaseLogAssetPrefix/$languageDir/$platformName.md';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(uiLocaleProvider);
    final asset = assetPath(locale);
    final future = rootBundle.loadString(asset);
    final content = FutureBuilder<String>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: Loading());
        }
        final source = snapshot.data;
        if (source == null) {
          return CEmpty(text: l10n.failedToReadUpdateLog);
        }
        return UpdateLogReleaseList(releases: UpdateLogParser.parse(source));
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
    if (context.isCompactScreen) {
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
