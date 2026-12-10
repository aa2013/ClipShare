import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/constants/ui_constants.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

class TextEditDialog extends StatefulWidget {
  final String title;
  final String? okText;
  final String labelText;
  final String initStr;
  final String hint;
  final bool autofocus;
  final bool Function(String)? verify;
  final String? errorText;
  final void Function(String) onOk;

  const TextEditDialog({
    super.key,
    required this.title,
    required this.labelText,
    required this.initStr,
    this.hint = '',
    required this.onOk,
    this.okText,
    this.verify,
    this.errorText,
    this.autofocus = true,
  });

  @override
  State<StatefulWidget> createState() {
    return _TextEditDialogState();
  }
}

class _TextEditDialogState extends State<TextEditDialog> {
  final _editor = TextEditingController();
  bool showErr = false;

  @override
  Widget build(BuildContext context) {
    _editor.text = widget.initStr;
    return CDialogPanel(
      title: widget.title,
      maxWidth: dialogFormMaxWidth,
      body: SizedBox(
        height: 80,
        child: CTextField(
          controller: _editor,
          autofocus: widget.autofocus,
          decoration: InputDecoration(
            hintText: widget.hint,
            labelText: widget.labelText,
            border: const OutlineInputBorder(),
            errorText: showErr ? widget.errorText : null,
          ),
          onChanged: (str) {
            if (showErr) {
              setState(() {
                showErr = false;
              });
            }
          },
        ),
      ),
      actions: [
        CButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          label: l10n.dialogCancelText,
        ),
        CButton(
          onPressed: () {
            if (widget.verify != null) {
              var valid = widget.verify!(_editor.text);
              if (!valid) {
                setState(() {
                  showErr = true;
                });
                return;
              }
            }
            Navigator.of(context).pop();
            widget.onOk.call(_editor.text);
          },
          label: widget.okText ?? l10n.dialogConfirmText,
        ),
      ],
    );
  }
}
