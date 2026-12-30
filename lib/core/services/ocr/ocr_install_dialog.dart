import 'dart:async';

import 'package:clipshare/core/constants/url_constants.dart';
import 'package:clipshare/core/services/model_resource/enums/model_resource_id.dart';
import 'package:clipshare/core/services/model_resource/model_resource_install.dart';
import 'package:clipshare/core/services/model_resource/model_resource_provider.dart';
import 'package:clipshare/core/services/ocr/ocr_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// OCR 模型缺失提示：说明安装方式并提供一键安装与手动下载入口。
///
/// 未安装模型时，自动识别开关与手动识别入口共用该弹窗做引导。
void showOcrModelInstallDialog(BuildContext context, WidgetRef ref) {
  dialogManager.tips(
    context,
    text: l10n.ocrModelMissing(l10n.compactNavSettings, l10n.settingsSectionModelResources),
    actions: DialogActions(
      confirm: DialogAction(
        text: l10n.modelResourceDownloadInstall,
        onPressed: () => unawaited(_installOcrModel(context, ref)),
      ),
      neutral: DialogAction(
        text: l10n.modelResourceManualDownload,
        onPressed: () => ppocrModelCollectionUrl.askOpenUrl(context),
      ),
      cancel: const DialogAction(),
    ),
  );
}

/// 下载并安装 OCR 模型；安装成功后释放已加载模型并刷新安装状态。
Future<void> _installOcrModel(BuildContext context, WidgetRef ref) async {
  final installed = await downloadAndInstallModelResource(context, ref, ModelResourceId.ppocr);
  if (!installed) {
    return;
  }
  await ref.read(ocrServiceProvider).reset();
  if (!context.mounted) {
    return;
  }
  final _ = await ref.refresh(modelResourceStatusProvider(ModelResourceId.ppocr).future);
  if (context.mounted) {
    toast.success(context, l10n.modelResourceInstallSuccess);
  }
}
