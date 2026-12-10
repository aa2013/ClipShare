import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/constants/ui_constants.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../base/radio_group.dart' as rg;

class SingleSelectDialog<T> extends StatelessWidget {
  final void Function(T value) onSelected;
  final List<rg.RadioData<T>> selections;
  final T defaultValue;

  const SingleSelectDialog._private({
    super.key,
    required this.onSelected,
    required this.defaultValue,
    required this.selections,
  });

  static DialogController show<T>({
    required BuildContext context,
    required void Function(T value) onSelected,
    required T defaultValue,
    required List<rg.RadioData<T>> selections,
    required String title,
    void Function()? onCancel,
    String? cancelText,
    List<Widget>? actions,
  }) {
    return dialogManager.open(
      context,
      CDialogPanel(
        title: title,
        maxWidth: dialogFormMaxWidth,
        body: SingleSelectDialog._private(
          onSelected: onSelected,
          defaultValue: defaultValue,
          selections: selections,
        ),
        actions:
            actions ??
            [
              CButton(
                onPressed: () {
                  if (onCancel == null) {
                    Navigator.pop(context);
                  } else {
                    onCancel.call();
                  }
                },
                label: cancelText ?? l10n.dialogCancelText,
              ),
            ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return rg.RadioGroup<T>(
      data: selections,
      defaultValue: defaultValue,
      onSelected: onSelected,
    );
  }
}
