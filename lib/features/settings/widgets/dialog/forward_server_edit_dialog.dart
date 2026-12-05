import 'dart:convert';
import 'dart:io';

import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/services/permission/permission_handler_facade.dart';
import 'package:clipshare/core/services/permission/permission_helper.dart';
import 'package:clipshare/core/services/transport/client/socket/forward_socket_client.dart';
import 'package:clipshare/core/services/transport/enums/forward_msg_type.dart';
import 'package:clipshare/core/services/transport/socket/forward/forward_server_provider.dart';
import 'package:clipshare/core/settings/forward/forward_server_config.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/routing/app_routes.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/widgets/loading/loading.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class ForwardServerEditDialog extends ConsumerStatefulWidget {
  final void Function(ForwardServerConfig serverConfig) onOk;
  final ForwardServerConfig? initValue;

  const ForwardServerEditDialog({
    super.key,
    this.initValue,
    required this.onOk,
  });

  @override
  ConsumerState<ForwardServerEditDialog> createState() => _ForwardServerEditDialogState();
}

class _ForwardServerEditDialogState extends ConsumerState<ForwardServerEditDialog> {
  final tag = 'ForwardServerEditDialog';
  final hostEditor = TextEditingController();
  final portEditor = TextEditingController();
  final keyEditor = TextEditingController();
  String? hostErrText;
  String? portErrText;
  String? keyErrText;
  bool useKey = false;
  bool detecting = false;
  String serverVersion = '';

  @override
  void initState() {
    super.initState();
    if (widget.initValue == null) return;
    reset(widget.initValue!);
  }

  void reset(ForwardServerConfig config) {
    hostEditor.text = config.host;
    portEditor.text = config.port.toString();
    if (config.key != null) {
      keyEditor.text = config.key!;
      useKey = true;
    }
  }

  bool checkHostEditor() {
    hostErrText = !hostEditor.text.isDomain && !hostEditor.text.isIPv4 && !hostEditor.text.isIPv6 ? l10n.pleaseInputValidDomainOrIpv4_6 : null;
    return hostErrText == null;
  }

  bool checkPortEditor() {
    portErrText = !portEditor.text.isPort ? l10n.pleaseInputValidPort : null;
    return portErrText == null;
  }

  bool checkKeyEditor() {
    if (useKey == false) return true;
    keyErrText = keyEditor.text == '' ? l10n.pleaseInputKey : null;
    return keyErrText == null;
  }

  bool checkIsValid() {
    var isValid = checkHostEditor();
    isValid &= checkPortEditor();
    isValid &= checkKeyEditor();
    setState(() {});
    return isValid;
  }

  void checkConn() {
    if (detecting || !checkIsValid()) {
      return;
    }
    setState(() {
      detecting = true;
      serverVersion = '';
    });
    final forwardServer = ref.read(forwardServerProvider.notifier);
    ForwardSocketClient.connect(
      ip: hostEditor.text,
      port: portEditor.text.toInt(),
      onConnected: (client) {
        final data = forwardServer.forwardClientBaseMsg
          ..addAll({
            'connType': ForwardConnType.check.name,
          });
        if (useKey) {
          data['key'] = keyEditor.text;
        }
        client.send(data);
      },
      onDone: (client) {
        if (mounted) {
          setState(() {
            detecting = false;
          });
        }
      },
      onMessage: (client, data) {
        Map<String, dynamic> json = jsonDecode(data);
        if (json.containsKey('version')) {
          if (mounted) {
            setState(() {
              serverVersion = json['version']?.toString() ?? '';
            });
          }
        }
        if (!json.containsKey('result')) {
          if (mounted) {
            dialogManager.tips(
              context,
              text: data,
              title: l10n.forwardServerUnknownResult,
            );
          }
        } else {
          String result = json['result'];
          if (result != 'success') {
            if (mounted) {
              dialogManager.tips(
                context,
                text: result,
                title: l10n.connectFailed,
              );
            }
          } else {
            String content = '';
            if (json.containsKey('unlimited')) {
              content = '${l10n.forwardServerUnlimitedDevices}\n';
            } else {
              if (!json.containsKey('deviceLimit')) {
                content = '${l10n.publicForwardServer}\n';
                if (json.containsKey('fileSyncRate')) {
                  content += "${l10n.forwardServerSyncFileRateLimit}: ${json["fileSyncRate"]} KB/s\n";
                } else if (json.containsKey('fileSyncNotAllowed')) {
                  content += '${l10n.forwardServerCannotSyncFile}\n';
                } else {
                  content += '${l10n.forwardServerNoLimits}\n';
                }
              } else {
                String deviceLimit = json['deviceLimit'];
                if (deviceLimit == '∞') {
                  deviceLimit = l10n.noLimits;
                } else {
                  deviceLimit += ' ${l10n.deviceUnit}';
                }
                String lifeSpan = json['lifeSpan'];
                if (lifeSpan == '∞') {
                  lifeSpan = l10n.noLimits;
                } else {
                  lifeSpan += ' ${l10n.day}';
                }
                String rate = json['rate'];
                if (rate == '∞') {
                  rate = l10n.noLimits;
                } else {
                  rate += ' KB/s';
                }
                String remaining = json['remaining'];
                if (remaining == '-1') {
                  remaining = l10n.forwardServerKeyNotStarted;
                } else if (remaining != '0') {
                  remaining = '${(remaining.toDouble() / (24 * 60 * 60)).toStringAsFixed(2)} 天';
                } else {
                  remaining = l10n.exhausted;
                }
                String remark = json['remark'];
                content =
                    ''
                    '${l10n.forwardServerDeviceConnectionLimit}: $deviceLimit\n'
                    '${l10n.forwardServerLifeSpan}: $lifeSpan\n'
                    '${l10n.forwardServerRemainingTime}: $remaining\n'
                    '${l10n.forwardServerRateLimit}: $rate\n';
                if (remark.isNotEmpty) {
                  content += '${l10n.forwardServerRemark}：\n$remark\n';
                }
              }
            }
            if (mounted) {
              dialogManager.tips(
                context,
                text: content,
                title: l10n.connectSuccess,
              );
            }
          }
        }
        if (mounted) {
          setState(() {
            detecting = false;
          });
        }
        client.close();
      },
      onError: (err, client) {
        logger.error(tag, 'onError $err');
        if (mounted) {
          dialogManager.tips(
            context,
            text: err.toString(),
            title: l10n.connectFailed,
          );
          setState(() {
            detecting = false;
          });
        }
      },
    ).catchError((err) {
      //返回的 Future 结果不会被使用，失败时以 empty 占位满足返回类型
      if (!mounted) {
        return ForwardSocketClient.empty;
      }
      dialogManager.tips(
        context,
        text: (err as SocketException).message,
        title: l10n.connectFailed,
      );
      setState(() {
        detecting = false;
      });
      return ForwardSocketClient.empty;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(l10n.configureForwardServerDialogTitle),
          if (isMobile)
            CTooltip(
              message: l10n.scan,
              child: IconButton(
                    onPressed: detecting
                        ? null
                        : () async {
                            var hasPerm = await PermissionHelper.testCameraPerm();
                            if (!hasPerm) {
                              await PermissionHelper.reqCameraPerm();
                              hasPerm = await PermissionHelper.testCameraPerm();
                              if (!hasPerm) {
                                if (!context.mounted) {
                                  return;
                                }
                                await dialogManager.tips(
                                  context,
                                  text: l10n.noCameraPermission,
                                  actions: const DialogActions(
                                    confirm: DialogAction(
                                      onPressed: openAppSettings
                                    )
                                  ),
                                );
                                return;
                              }
                            }
                            if (!context.mounted) {
                              return;
                            }
                            final json = await context.pushNamed<Map<String, dynamic>>(AppRoutes.qrScanner.name);
                            if (!context.mounted) {
                              return;
                            }
                            try {
                              if (json != null) {
                                final result = ForwardServerConfig.fromJson(json);
                                setState(() {
                                  reset(result);
                                });
                              } else {
                                await dialogManager.tips(context, text: l10n.qrCodeScanError);
                                logger.warn(tag, 'scan result is null');
                              }
                            } catch (err, stack) {
                              logger.error(tag, err, stack);
                              if (!context.mounted) {
                                return;
                              }
                              await dialogManager.tips(context, text: l10n.qrCodeScanError);
                            }
                          },
                icon: const Icon(
                  Icons.qr_code_scanner,
                  color: Colors.blueGrey,
                ),
              ),
            ),
        ],
      ),
      content: SizedBox(
        width: 350,
        child: IntrinsicHeight(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      enabled: !detecting,
                      controller: hostEditor,
                      autofocus: true,
                      decoration: InputDecoration(
                        hintText: l10n.domainAndIp,
                        labelText: l10n.host,
                        border: const OutlineInputBorder(),
                        errorText: hostErrText,
                        helperText: '',
                      ),
                      onChanged: (str) {
                        checkHostEditor();
                        setState(() {});
                      },
                    ),
                  ),
                  const SizedBox(width: 4),
                  SizedBox(
                    width: 80,
                    child: TextField(
                      enabled: !detecting,
                      controller: portEditor,
                      decoration: InputDecoration(
                        hintText: l10n.port,
                        labelText: l10n.port,
                        border: const OutlineInputBorder(),
                        errorText: portErrText,
                        helperText: '',
                        helperMaxLines: 2,
                      ),
                      onChanged: (str) {
                        checkPortEditor();
                        setState(() {});
                      },
                    ),
                  ),
                ],
              ),
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                child: CheckboxListTile(
                  enabled: !detecting,
                  title: Text(l10n.useKey),
                  value: useKey,
                  onChanged: (v) {
                    if (v == false) {
                      keyErrText = null;
                    }
                    setState(() {
                      useKey = v ?? false;
                    });
                  },
                ),
              ),
              Visibility(
                visible: useKey,
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        enabled: !detecting,
                        keyboardType: TextInputType.multiline,
                        minLines: 3,
                        maxLines: 3,
                        controller: keyEditor,
                        decoration: InputDecoration(
                          hintText: l10n.accessKey,
                          labelText: l10n.pleaseInputAccessKey,
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                          border: const OutlineInputBorder(),
                          errorText: keyErrText,
                          helperText: '',
                        ),
                        onChanged: (str) {
                          checkKeyEditor();
                          setState(() {});
                        },
                      ),
                    ),
                  ],
                ),
              ),
              if (serverVersion.isNotEmpty)
                Padding(
                  padding: 16.insetL,
                  child: Text('${l10n.version}: $serverVersion'),
                ),
            ],
          ),
        ),
      ),
      actions: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Visibility(
              visible: !detecting,
              replacement: const Loading(
                width: 20,
              ),
              child: TextButton(
                onPressed: () {
                  checkConn();
                },
                child: Text(l10n.checkConnection),
              ),
            ),
            IntrinsicWidth(
              child: Row(
                children: [
                  TextButton(
                    onPressed: detecting
                        ? null
                        : () {
                            Navigator.of(context).pop();
                          },
                    child: Text(l10n.dialogCancelText),
                  ),
                  TextButton(
                    onPressed: detecting
                        ? null
                        : () {
                            if (hostErrText != null || portErrText != null || keyErrText != null) {
                              return;
                            }
                            widget.onOk(
                              ForwardServerConfig(
                                host: hostEditor.text,
                                port: portEditor.text.toInt(),
                                key: useKey ? keyEditor.text : null,
                              ),
                            );
                            Navigator.of(context).pop();
                          },
                    child: Text(l10n.dialogConfirmText),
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
