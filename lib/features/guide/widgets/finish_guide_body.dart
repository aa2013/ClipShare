import 'package:clipshare/features/guide/models/guide_step.dart';
import 'package:clipshare/features/guide/widgets/guide_step_scaffold.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 引导结束步骤的内容。
class FinishGuideBody extends StatelessWidget {
  /// 步骤描述。
  final GuideStep step;

  /// 进入主界面的回调，由页面统一处理跳转与重复触发保护。
  final VoidCallback onEnterApp;

  const FinishGuideBody({
    super.key,
    required this.step,
    required this.onEnterApp,
  });

  @override
  Widget build(BuildContext context) {
    return GuideStepScaffold(
      step: step,
      footer: CButton(
        onPressed: onEnterApp,
        leading: const Icon(Icons.arrow_circle_right, color: Colors.blue),
        label: l10n.enterSoftware,
      ),
    );
  }
}