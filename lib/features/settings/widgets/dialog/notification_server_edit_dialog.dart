import 'package:clipshare/core/services/transport/utils/notification_server_util.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/models/exception_info.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/widgets/loading/loading.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';

class NotificationServerEditDialog extends StatefulWidget {
  final String title;
  final String? okText;
  final String labelText;
  final String initStr;
  final String hint;
  final bool autofocus;
  final bool Function(String)? verify;
  final String? errorText;
  final void Function(String) onOk;

  const NotificationServerEditDialog({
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
    return _NotificationServerEditDialogState();
  }
}

class _NotificationServerEditDialogState extends State<NotificationServerEditDialog> {
  final _editor = TextEditingController();
  bool showErr = false;
  bool testingConnection = false;
  String version = '';

  @override
  void initState() {
    super.initState();

    _editor.text = widget.initStr;
  }

  bool validateFields() {
    if (widget.verify != null) {
      var valid = widget.verify!(_editor.text);
      if (!valid) {
        setState(() {
          showErr = true;
        });
        return false;
      }
      setState(() {
        showErr = false;
      });
    }
    return true;
  }

  Future<void> _testConnection() async {
    if (validateFields()) {
      setState(() {
        testingConnection = true;
      });
      ExceptionInfo? exception;
      try {
        final serverVersion = await NotificationServerUtil.getVersion(_editor.text);
        assert(serverVersion.isNotEmpty);
        setState(() {
          version = serverVersion;
        });
      } catch (err, stack) {
        exception = ExceptionInfo(err: err, stackTrace: stack);
      }
      if (!mounted) {
        return;
      }
      if (!testingConnection) {
        return;
      }
      setState(() {
        testingConnection = false;
        if (exception != null) {
          version = '';
        }
      });
      if (exception != null) {
        dialogManager.tips( context, text: '${exception.err}, ${exception.stackTrace}', title: l10n.connectFailed);
      } else {
        dialogManager.tips( context, text: l10n.connectSuccess, title: l10n.connectSuccess);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: IntrinsicHeight(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _editor,
              autofocus: widget.autofocus,
              decoration: InputDecoration(
                enabled: !testingConnection,
                hintText: widget.hint,
                labelText: widget.labelText,
                hintStyle: const TextStyle(color: Colors.grey),
                border: const OutlineInputBorder(),
                errorText: showErr ? widget.errorText : null,
              ),
              onChanged: (str) {
                validateFields();
              },
            ),
            const SizedBox(height: 5),
            Visibility(
              visible: version.isNotEmpty,
              child: Text('${l10n.version}: $version'),
            ),
          ],
        ),
      ),
      actions: [
        Row(
          children: [
            Visibility(
              visible: testingConnection,
              replacement: CButton(
                onPressed: _testConnection,
                label: l10n.checkConnection,
              ),
              child: const Loading(),
            ),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  CButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    label: l10n.dialogCancelText,
                  ),
                  CButton(
                    onPressed: testingConnection
                        ? null
                        : () {
                            if (!validateFields()) {
                              return;
                            }
                            Navigator.of(context).pop();
                            widget.onOk.call(_editor.text);
                          },
                    label: widget.okText ?? l10n.dialogConfirmText,
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
