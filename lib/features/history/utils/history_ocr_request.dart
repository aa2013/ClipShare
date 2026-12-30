import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/core/services/model_resource/enums/model_resource_id.dart';
import 'package:clipshare/core/services/model_resource/model_resource_provider.dart';
import 'package:clipshare/core/services/ocr/history_ocr_provider.dart';
import 'package:clipshare/core/services/ocr/ocr_install_dialog.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 手动发起文字识别：模型未安装时弹窗引导安装，否则交给识别编排执行。
///
/// 卡片右键菜单、预览页、详情抽屉与小屏底部面板共用该入口，
/// 保证未安装模型时的提示与判定只有一处。
Future<void> requestHistoryOcr(
  BuildContext context,
  WidgetRef ref,
  History history,
) async {
  if (!history.canOcr) {
    return;
  }
  final status = await ref.read(modelResourceStatusProvider(ModelResourceId.ppocr).future);
  if (!status.installed) {
    if (context.mounted) {
      showOcrModelInstallDialog(context, ref);
    }
    return;
  }
  ref.read(historyOcrProvider.notifier).recognizeManually(history);
}
