import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/constants/regex_constants.dart';
import 'package:clipshare/core/services/permission/permission_handler_facade.dart';
import 'package:clipshare/core/services/permission/permission_helper.dart';
import 'package:clipshare/core/services/transport/extensions/storage_config_extension.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/routing/app_routes.dart';
import 'package:clipshare/shared/constants/ui_constants.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/models/storage/web_dav_config.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/widgets/base/dialog_footer_row.dart';
import 'package:clipshare/shared/widgets/file_browser.dart';
import 'package:clipshare/shared/widgets/loading/loading.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class WebDAVConfigEditDialog extends StatefulWidget {
  final void Function(WebDAVConfig config) onOk;
  final WebDAVConfig? initValue;

  const WebDAVConfigEditDialog({
    super.key,
    this.initValue,
    required this.onOk,
  });

  @override
  State<StatefulWidget> createState() => _WebDAVConfigEditDialogState();
}

class _WebDAVConfigEditDialogState extends State<WebDAVConfigEditDialog> {
  static const tag = 'WebDAVConfigEditDialog';
  final nameEditor = TextEditingController();
  final serverEditor = TextEditingController();
  final usernameEditor = TextEditingController();
  final passwordEditor = TextEditingController();
  final baseDirEditor = TextEditingController(text: '/');
  final uaEditor = TextEditingController();

  bool _obscurePassword = true;
  String? nameErrText;
  String? serverErrText;
  String? usernameErrText;
  String? passwordErrText;
  String? baseDirErrText;
  bool testingConnection = false;

  WebDAVConfig get config => WebDAVConfig(
    displayName: nameEditor.text,
    server: serverEditor.text,
    username: usernameEditor.text,
    password: passwordEditor.text,
    baseDir: baseDirEditor.text,
    userAgent: uaEditor.text.isNotEmpty ? uaEditor.text : null,
  );

  @override
  void initState() {
    super.initState();
    if (widget.initValue != null) {
      reset(widget.initValue!);
    }
  }

  void reset(WebDAVConfig config) {
    nameEditor.text = config.displayName;
    serverEditor.text = config.server;
    usernameEditor.text = config.username;
    passwordEditor.text = config.password;
    baseDirEditor.text = config.baseDir;
    uaEditor.text = config.userAgent ?? '';
  }

  bool validateNameEditor() {
    bool isValid;
    if (nameEditor.text.isEmpty) {
      nameErrText = l10n.nameRequired;
      isValid = false;
    } else {
      nameErrText = null;
      isValid = true;
    }
    setState(() {});
    return isValid;
  }

  bool validateServerEditor() {
    bool isValid;
    if (serverEditor.text.isEmpty) {
      serverErrText = l10n.webdavServerUrlRequired;
      isValid = false;
    } else if (!serverEditor.text.startsWith('http://') && !serverEditor.text.startsWith('https://')) {
      serverErrText = l10n.webdavUrlMustStartWithHttp;
      isValid = false;
    } else if (!serverEditor.text.matchRegExp(httpUrlRegex)) {
      serverErrText = l10n.pleaseInputCorrectURL;
      isValid = false;
    } else {
      serverErrText = null;
      isValid = true;
    }
    setState(() {});
    return isValid;
  }

  bool validateUsernameEditor() {
    bool isValid;
    if (usernameEditor.text.isEmpty) {
      usernameErrText = l10n.usernameRequired;
      isValid = false;
    } else {
      usernameErrText = null;
      isValid = true;
    }
    setState(() {});
    return isValid;
  }

  bool validatePasswordEditor() {
    bool isValid;
    if (passwordEditor.text.isEmpty) {
      passwordErrText = l10n.passwordRequired;
      isValid = false;
    } else {
      passwordErrText = null;
      isValid = true;
    }
    setState(() {});
    return isValid;
  }

  bool validateBaseDirEditor() {
    bool isValid;
    if (baseDirEditor.text.isEmpty) {
      baseDirErrText = l10n.baseDirectoryRequired;
      isValid = false;
    } else if (!baseDirEditor.text.startsWith('/')) {
      baseDirErrText = l10n.baseDirectoryMustStartWithSlash;
      isValid = false;
    } else {
      baseDirErrText = null;
      isValid = true;
    }
    setState(() {});
    return isValid;
  }

  bool validateFields([bool verifyBaseDir = true]) {
    final isNameValid = validateNameEditor();
    final isServerValid = validateServerEditor();
    final isUsernameValid = validateUsernameEditor();
    final isPasswordValid = validatePasswordEditor();
    final isBaseDirValid = !verifyBaseDir || validateBaseDirEditor();

    return isNameValid && isServerValid && isUsernameValid && isPasswordValid && isBaseDirValid;
  }

  Future<void> _testConnection() async {
    if (validateFields(false)) {
      setState(() {
        testingConnection = true;
      });
      final exception = await config.toClient().testConnect();
      if (!mounted) {
        return;
      }
      if (!testingConnection) {
        return;
      }
      setState(() {
        testingConnection = false;
      });
      if (exception != null) {
        await dialogManager.tips( context, text: '${exception.err}, ${exception.stackTrace}', title: l10n.connectFailed);
      } else {
        await dialogManager.tips( context, text: l10n.connectSuccess, title: l10n.connectSuccess);
      }
    }
  }

  /// 扫描 WebDAV 配置二维码并填入表单；二维码无效或解析失败时提示错误。
  Future<void> _scanConfig() async {
    var hasPerm = await PermissionHelper.testCameraPerm();
    if (!hasPerm) {
      await PermissionHelper.reqCameraPerm();
      hasPerm = await PermissionHelper.testCameraPerm();
      if (!hasPerm) {
        if (!mounted) {
          return;
        }
        await dialogManager.tips(
          context,
          text: l10n.noCameraPermission,
          actions: const DialogActions(
            confirm: DialogAction(onPressed: openAppSettings),
          ),
        );
        return;
      }
    }
    if (!mounted) {
      return;
    }
    final json = await context.pushNamed<Map<String, dynamic>>(AppRoutes.qrScanner.name);
    if (!mounted) {
      return;
    }
    try {
      if (json == null) {
        await dialogManager.tips(context, text: l10n.qrCodeScanError);
        logger.warn(tag, 'scan result is null');
        return;
      }
      final result = WebDAVConfig.fromJson(json);
      setState(() {
        reset(result);
      });
    } catch (err, stack) {
      logger.error(tag, err, stack);
      if (!mounted) {
        return;
      }
      await dialogManager.tips(context, text: l10n.qrCodeScanError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.currentTheme;
    final textStyle = theme.textTheme.labelMedium?.copyWith(
      fontWeight: FontWeight.w400,
      color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
    );
    return SafeArea(
      child: CDialogPanel(
        title: l10n.configureWebDAVServer,
        maxWidth: dialogFormMaxWidth,
        maxHeight: context.screenHeight * dialogMaxHeightRatio,
        body: SizedBox(
          width: 350,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CTextField(
                  controller: nameEditor,
                  enabled: !testingConnection,
                  decoration: InputDecoration(
                    labelText: l10n.configName,
                    errorText: nameErrText,
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (v) {
                    validateNameEditor();
                  },
                ),
                const SizedBox(height: 16),
                CTextField(
                  controller: serverEditor,
                  enabled: !testingConnection,
                  decoration: InputDecoration(
                    labelText: l10n.serverUrl,
                    hintText: 'https://example.com/webdav',
                    hintStyle: TextStyle(color: Colors.grey[400]),
                    errorText: serverErrText,
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (v) {
                    validateServerEditor();
                  },
                ),
                const SizedBox(height: 16),
                CTextField(
                  controller: usernameEditor,
                  enabled: !testingConnection,
                  decoration: InputDecoration(
                    labelText: l10n.username,
                    errorText: usernameErrText,
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (v) {
                    validateUsernameEditor();
                  },
                ),
                const SizedBox(height: 16),
                CTextField(
                  controller: passwordEditor,
                  enabled: !testingConnection,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: l10n.password,
                    errorText: passwordErrText,
                    border: const OutlineInputBorder(),
                    suffixIcon: CIconButton(
                      size: .sm,
                      icon: Icon(
                        _obscurePassword ? Icons.visibility : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                  ),
                  onChanged: (v) {
                    validatePasswordEditor();
                  },
                ),
                const SizedBox(height: 16),

                //user-agent
                CTextField(
                  controller: uaEditor,
                  enabled: !testingConnection,
                  decoration: InputDecoration(
                    labelText: 'User-Agent (${l10n.optional})',
                    hintStyle: TextStyle(color: Colors.grey[400]),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: CTooltip(
                        message: l10n.readonly,
                        child: CTextField(
                          controller: baseDirEditor,
                          readOnly: true,
                          decoration: InputDecoration(
                            labelText: l10n.storagePath,
                            hintText: l10n.storagePathHint,
                            hintStyle: TextStyle(color: Colors.grey[400]),
                            errorText: baseDirErrText,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    CButton(
                      onPressed: testingConnection
                          ? null
                          : () {
                              DialogController? dialog;
                              String selectedPath = baseDirEditor.text;
                              dialog = dialogManager.open(
                                context,
                                SafeArea(
                                  child: CDialogPanel(
                                    title: l10n.selectStoragePath,
                                    maxWidth: dialogFormMaxWidth,
                                    maxHeight: context.screenHeight * dialogMaxHeightRatio,
                                    body: SizedBox(
                                      width: 350,
                                      child: FileBrowser(
                                        onLoadFiles: (String path) async {
                                          selectedPath = path.unixPath;
                                          final tempConfig = config.copyWith(baseDir: unixDirSeparate);
                                          final list = await tempConfig.toClient().list(path: path);
                                          return list.where((item) => item.isDir).map((item) => FileItem(name: item.name, isDirectory: true, fullPath: item.path)).toList();
                                        },
                                        onCreateDirectory: (current, name) {
                                          final tempConfig = config.copyWith(baseDir: unixDirSeparate);
                                          final client = tempConfig.toClient();
                                          return client.createDirectory('$current/$name/');
                                        },
                                        shouldShowUpLevel: (path) => path != unixDirSeparate || path.isNullOrEmpty,
                                        initialPath: unixDirSeparate,
                                      ),
                                    ),
                                    actions: [
                                      CButton(
                                        onPressed: () => dialog?.close(),
                                        label: l10n.dialogCancelText,
                                      ),
                                      CButton(
                                        onPressed: () {
                                          baseDirEditor.text = selectedPath;
                                          dialog?.close();
                                          validateFields();
                                        },
                                        label: l10n.dialogConfirmText,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                      label: l10n.selection,
                    ),
                  ],
                ),

                const SizedBox(height: 4),
                Text(
                  l10n.storagePathTips,
                  style: textStyle,
                ),
              ],
            ),
          ),
        ),
        actions: [
          DialogFooterRow(
            leading: [
              if (isMobile)
                CIconButton(
                  tooltip: l10n.scan,
                  onPressed: testingConnection ? null : _scanConfig,
                  icon: const Icon(
                    Icons.qr_code_scanner,
                    color: Colors.blueGrey,
                  ),
                ),
              Visibility(
                visible: testingConnection,
                replacement: CButton(
                  onPressed: _testConnection,
                  label: l10n.checkConnection,
                ),
                child: const Loading(),
              ),
            ],
            actions: [
              CButton(
                onPressed: () {
                  if (testingConnection) {
                    setState(() {
                      testingConnection = false;
                    });
                    return;
                  }
                  Navigator.of(context).pop();
                },
                label: l10n.dialogCancelText,
              ),
              CButton(
                onPressed: testingConnection
                    ? null
                    : () {
                        if (validateFields()) {
                          widget.onOk(config);
                          Navigator.of(context).pop();
                        }
                      },
                label: l10n.save,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
