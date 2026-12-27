import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:clipshare/core/extensions/file_extension.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/platform/android/screenshot_detect_provider.dart';
import 'package:clipshare/core/services/backup/backup_provider.dart';
import 'package:clipshare/core/services/backup/backup_source.dart';
import 'package:clipshare/core/services/backup/backup_type.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/core/services/transport/client/storage/storage_client.dart';
import 'package:clipshare/core/services/transport/extensions/storage_config_extension.dart';
import 'package:clipshare/core/settings/app_paths/app_paths_provider.dart';
import 'package:clipshare/core/settings/forward/forward_settings_provider.dart';
import 'package:clipshare/features/history/providers/history_provider.dart';
import 'package:clipshare/features/settings/pages/settings_section_view_base.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card_group.dart';
import 'package:clipshare/features/settings/widgets/card/setting_entry.dart';
import 'package:clipshare/features/settings/widgets/dialog/s3_config_edit_dialog.dart';
import 'package:clipshare/features/settings/widgets/dialog/webdav_config_edit_dialog.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/constants/ui_constants.dart';
import 'package:clipshare/shared/exceptions/user_cancel_backup_exception.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/file_util.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/file_browser.dart';
import 'package:clipshare/shared/widgets/loading/loading.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class SettingsBackupPage extends SettingsSectionView {
  const SettingsBackupPage({super.key, super.embedded}) : super(section: .backup);

  @override
  List<Widget> buildCards(BuildContext context, WidgetRef ref) {
    return [
      SettingCardGroup(
        showHeader: showGroupHeader,
        groupName: l10n.backupRestore,
        icon: MdiIcons.backupRestore,
        cardList: buildSettingEntries(context, ref),
      ),
    ];
  }

  @override
  List<SettingEntry> buildSettingEntries(BuildContext context, WidgetRef ref) {
    return [
      SettingCard(
        searchKeys: const [
          .backup,
          .backupSettingDesc,
        ],
        title: Text(l10n.backup),
        description: Text(l10n.backupSettingDesc),
        value: null,
        action: (v) {
          return CButton(
            onPressed: () => _startBackup(context, ref),
            label: l10n.startUp,
          );
        },
      ),
      SettingCard(
        searchKeys: const [
          .restore,
          .restoreSettingDesc,
        ],
        title: Text(l10n.restore),
        description: Text(l10n.restoreSettingDesc),
        value: null,
        action: (v) {
          return CButton(
            onPressed: () => _restore(context, ref),
            label: l10n.selection,
          );
        },
      ),
    ];
  }
}

/// 备份恢复页面交互逻辑
const _tag = 'SettingsBackupPage';

/// 备份文件的存储目录名（存储根目录下的公开路径）。
const _backupDirName = 'backup';

///选择备份恢复项
Future<List<BackupType>> _showBackupTypesDialog(BuildContext context) {
  final completer = Completer<List<BackupType>>();
  final types = BackupType.values.where((item) => item != .version).toList();
  List<BackupType>? committed;
  late final DialogController controller;
  controller = dialogManager.open(
    context,
    CPickerDialog(
      open: true,
      // 遮罩与模糊由路由过渡绘制，选择器不再叠加一层
      scrim: false,
      title: l10n.selectBackupItems,
      options: [
        for (final item in types) CPickerOption(key: item.name, label: item.label),
      ],
      selected: [for (final item in types) item.name],
      searchable: false,
      cancelText: l10n.dialogCancelText,
      confirmText: l10n.dialogConfirmText,
      onCommit: (keys) {
        committed = [for (final key in keys) BackupType.values.byName(key)];
        return true;
      },
      onClose: () {
        controller.close();
        if (!completer.isCompleted) {
          completer.complete(committed ?? const []);
        }
      },
    ),
  );
  unawaited(controller.future.then((_) {
    if (!completer.isCompleted) {
      completer.complete(const []);
    }
  }));
  return completer.future;
}

///保存 WebDAV 配置并刷新转发设置
Future<bool> _configWebdav(BuildContext context, WidgetRef ref) async {
  final completer = Completer<bool>();
  final configDao = ref.configDao;
  final webdavConfig = ref.read(forwardSettingsProvider).requireValue.webdavConfig;
  final dialog = dialogManager.open(
    context,
    WebDAVConfigEditDialog(
      initValue: webdavConfig,
      onOk: (config) async {
        await configDao.addOrUpdate(.webdavConfig, jsonEncode(config));
        final _ = await ref.refresh(forwardSettingsProvider.future);
        completer.complete(true);
      },
    ),
  );
  await dialog.future;
  if (!completer.isCompleted) {
    completer.complete(false);
  }
  return completer.future;
}

///保存 S3 配置并刷新转发设置
Future<bool> _configS3(BuildContext context, WidgetRef ref) async {
  final completer = Completer<bool>();
  final configDao = ref.configDao;
  final s3Config = ref.read(forwardSettingsProvider).requireValue.s3Config;
  final dialog = dialogManager.open(
    context,
    S3ConfigEditDialog(
      initValue: s3Config,
      onOk: (config) async {
        await configDao.addOrUpdate(.s3Config, jsonEncode(config));
        final _ = await ref.refresh(forwardSettingsProvider.future);
        completer.complete(true);
      },
    ),
  );
  await dialog.future;
  if (!completer.isCompleted) {
    completer.complete(false);
  }
  return completer.future;
}

///备份来源选项内容：名称、配置描述与编辑入口，配置保存后自动刷新
class _BackupSourceOptionBody extends ConsumerWidget {
  final BackupSource source;

  const _BackupSourceOptionBody({required this.source});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.currentTheme;
    final textStyle = theme.textTheme.labelMedium?.copyWith(
      fontWeight: FontWeight.w400,
      color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
    );
    final forwardSettings = ref.watch(forwardSettingsProvider).requireValue;
    final isS3 = source == .s3;
    final configName = isS3 ? forwardSettings.s3Config?.displayName : forwardSettings.webdavConfig?.displayName;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(source.label),
              Text(
                configName ?? l10n.notConfigured,
                style: textStyle,
              ),
            ],
          ),
        ),
        Visibility(
          visible: configName != null,
          child: CIconButton(
            tooltip: l10n.modify,
            onPressed: () {
              if (isS3) {
                _configS3(context, ref);
              } else {
                _configWebdav(context, ref);
              }
            },
            icon: const Icon(
              Icons.edit_note,
              color: Colors.blueGrey,
            ),
          ),
        ),
      ],
    );
  }
}

///选择备份恢复来源，本地，s3，webdav
Future<BackupSource?> _showBackupSourceDialog(BuildContext context, WidgetRef ref) {
  final completer = Completer<BackupSource?>();
  late final DialogController controller;
  controller = dialogManager.open(
    context,
    CPickerDialog(
      open: true,
      // 遮罩与模糊由路由过渡绘制，选择器不再叠加一层
      scrim: false,
      title: l10n.selectBackupSource,
      options: [
        for (final item in BackupSource.values.where((item) => item != .unknown))
          CPickerOption(
            key: item.name,
            label: item.label,
            child: item == .local ? null : _BackupSourceOptionBody(source: item),
          ),
      ],
      multiple: false,
      searchable: false,
      cancelText: l10n.dialogCancelText,
      confirmText: l10n.dialogConfirmText,
      onCommit: (keys) async {
        if (keys.isEmpty) {
          return false;
        }
        final source = BackupSource.values.byName(keys.single);
        if (source == .s3 && ref.read(forwardSettingsProvider).requireValue.s3Config == null) {
          //配置s3
          if (!await _configS3(context, ref)) {
            completer.complete(null);
            return true;
          }
        }
        if (source == .webdav && ref.read(forwardSettingsProvider).requireValue.webdavConfig == null) {
          //配置 webDAV
          if (!context.mounted) {
            completer.complete(null);
            return true;
          }
          if (!await _configWebdav(context, ref)) {
            completer.complete(null);
            return true;
          }
        }
        completer.complete(source);
        return true;
      },
      onClose: () {
        controller.close();
        if (!completer.isCompleted) {
          completer.complete(null);
        }
      },
    ),
  );
  return completer.future;
}

///备份
Future<void> _startBackup(BuildContext context, WidgetRef ref) async {
  final backupTypes = await _showBackupTypesDialog(context);
  if (!context.mounted) {
    return;
  }
  if (backupTypes.isEmpty) {
    toast.warn(context, l10n.userCancelled);
    return;
  }
  final backupSource = await _showBackupSourceDialog(context, ref);
  if (!context.mounted) {
    return;
  }
  if (backupSource == null) {
    toast.warn(context, l10n.userCancelled);
    return;
  }
  //若为存储服务，文件写入临时位置，备份完毕后上传至存储服务
  String? path;
  StorageClient? storageClient;
  if (backupSource == .local) {
    final result = await FileUtil.pickWritableDirectory();
    if (!context.mounted) {
      return;
    }
    if (result.isUnwritable) {
      dialogManager.tips(context, text: l10n.unWriteablePathTips);
      return;
    }
    path = result.path;
  } else {
    final forwardSettings = ref.read(forwardSettingsProvider).requireValue;
    path = ref.read(appPathsProvider).requireValue.documentsPath;
    if (backupSource == .webdav) {
      storageClient = forwardSettings.webdavConfig?.toClient();
    } else {
      storageClient = forwardSettings.s3Config?.toClient();
    }
    if (storageClient == null) {
      var text = l10n.forwardSettingsForwardEnableRequiredWebDAVText;
      if (backupSource != .webdav) {
        text = l10n.forwardSettingsForwardEnableRequiredS3Text;
      }
      dialogManager.tips(context, text: text);
      return;
    }
  }
  if (path == null) {
    return;
  }
  final backupNotifier = ref.read(backupProvider.notifier);
  final dialog = dialogManager.loading(
    context,
    dismissible: false,
    showCancel: true,
    loadingText: l10n.exporting,
    onCancel: () {
      backupNotifier.cancel();
      toast.success(context, l10n.userCancelled);
    },
  );
  await Future.delayed(200.ms);
  final screenshotDetector = ref.read(screenshotDetectProvider.notifier);
  try {
    //如果启用了截图复制，临时关闭
    screenshotDetector.stopListenScreenshot();
    final result = await backupNotifier.backup(Directory(path), backupTypes);
    dialog.close();
    if (!context.mounted) {
      return;
    }
    if (!result.success) {
      final err = result.exception?.err;
      if (err is UserCancelBackup) {
        toast.warn(context, l10n.cancelled);
      } else {
        dialogManager.tips(context, text: l10n.exportFailedAndViewLogs);
      }
    } else {
      //文件备份完毕，若为存储服务，上传，显示上传进度弹窗
      var text = l10n.exportSuccess;
      if (storageClient != null) {
        final loadingController = LoadingProgressController(total: 100);
        final uploadDialog = dialogManager.loading(
          context,
          dismissible: false,
          loadingText: l10n.uploading,
          controller: loadingController,
        );
        final localPath = result.localPath!;
        final backupFileName = File(localPath).fileName;
        final uploadSuccess = await storageClient.uploadFile(
          '$_backupDirName/$backupFileName',
          localPath,
          createDir: true,
          onProgress: (count, total) {
            int percentage = (count * 100 / total).toInt();
            loadingController.update(percentage);
          },
        );
        await uploadDialog.close();
        if (!context.mounted) {
          return;
        }
        if (uploadSuccess) {
          File(localPath).delete();
        } else {
          text = l10n.exportFailedAndViewLogs;
        }
      }
      dialogManager.tips(context, text: text);
    }
  } catch (err, stack) {
    logger.error(_tag, '$err,$stack');
    if (!context.mounted) {
      return;
    }
    dialogManager.tips(context, text: l10n.exportFailedAndViewLogs);
  } finally {
    dialog.close();
    //恢复截图复制
    screenshotDetector.startListenScreenshot();
  }
}

///恢复备份
Future<void> _restore(BuildContext context, WidgetRef ref) async {
  final backupTypes = await _showBackupTypesDialog(context);
  if (!context.mounted) {
    return;
  }
  if (backupTypes.isEmpty) {
    toast.warn(context, l10n.userCancelled);
    return;
  }
  final backupSource = await _showBackupSourceDialog(context, ref);
  if (!context.mounted) {
    return;
  }
  if (backupSource == null) {
    toast.warn(context, l10n.userCancelled);
    return;
  }
  String? localFilePath;
  StorageClient? storageClient;
  //若为存储服务，显示文件列表然后下载到临时目录执行解压，显示下载进度弹窗
  if (backupSource == .local) {
    final files = await FilePicker.pickFiles();
    if (files.isEmpty) {
      return;
    }
    final filePath = files.first.path;
    if (filePath == null) {
      return;
    }
    localFilePath = filePath;
  } else {
    final forwardSettings = ref.read(forwardSettingsProvider).requireValue;
    if (backupSource == .webdav) {
      storageClient = forwardSettings.webdavConfig?.toClient();
    } else {
      storageClient = forwardSettings.s3Config?.toClient();
    }
    if (storageClient == null) {
      var text = l10n.forwardSettingsForwardEnableRequiredWebDAVText;
      if (backupSource != .webdav) {
        text = l10n.forwardSettingsForwardEnableRequiredS3Text;
      }
      dialogManager.tips(context, text: text);
      return;
    }
    // 备份文件固定存放在存储根目录下的 backup 中（公开路径，baseDir 由客户端自己拼）
    if (!await storageClient.isDirectory(_backupDirName)) {
      if (!await storageClient.createDirectory(_backupDirName)) {
        if (!context.mounted) {
          return;
        }
        dialogManager.tips(context, text: l10n.createFolder);
        return;
      }
    }
    if (!context.mounted) {
      return;
    }

    FileItem? selectedFile;
    late DialogController fileBrowserDialog;
    fileBrowserDialog = dialogManager.open(
      context,
      SafeArea(
        child: CDialogPanel(
          title: l10n.selectStoragePath,
          maxWidth: dialogFormMaxWidth,
          maxHeight: context.screenHeight * dialogMaxHeightRatio,
          body: SizedBox(
            width: 350,
            child: FileBrowser(
              // 文件浏览器直接使用公开路径（以 '/' 表示存储根），存储客户端自行补 baseDir
              onLoadFiles: (String path) async {
                final list = await storageClient!.list(path: path);
                return list.where((item) => item.isDir || item.name.endsWith('.zip')).map((item) => FileItem(name: item.name, isDirectory: item.isDir, fullPath: item.path)).toList();
              },
              shouldShowUpLevel: (path) => path != unixDirSeparate,
              initialPath: '$unixDirSeparate$_backupDirName',
              onFileClicked: (item) {
                selectedFile = item;
                fileBrowserDialog.close();
              },
            ),
          ),
          actions: [
            CButton(
              onPressed: () => fileBrowserDialog.close(),
              label: l10n.dialogCancelText,
            ),
          ],
        ),
      ),
    );
    await fileBrowserDialog.future;
    if (!context.mounted) {
      return;
    }
    if (selectedFile?.fullPath == null) {
      toast.warn(context, l10n.userCancelled);
      return;
    }
    localFilePath = '${ref.read(appPathsProvider).requireValue.documentsPath}/${selectedFile!.name}'.normalizePath;
    final loadingController = LoadingProgressController();
    final loadingDialog = dialogManager.loading(
      context,
      loadingText: l10n.downloading,
      controller: loadingController,
    );
    final downloadResult = await storageClient.downloadFile(
      selectedFile!.fullPath!,
      localFilePath,
      onProgress: (int count, int total) {
        int percentage = (count * 100 / total).toInt();
        loadingController.update(percentage, 100);
      },
    );
    await loadingDialog.close();
    if (!context.mounted) {
      return;
    }
    if (!downloadResult) {
      dialogManager.tips(context, text: l10n.downloadFailed);
      return;
    }
  }
  if (!context.mounted) {
    return;
  }
  var loadingController = LoadingProgressController();
  final backupNotifier = ref.read(backupProvider.notifier);
  final dialog = dialogManager.loading(
    context,
    dismissible: false,
    showCancel: true,
    loadingText: l10n.importing,
    controller: loadingController,
    onCancel: () {
      backupNotifier.cancel();
    },
  );
  await Future.delayed(200.ms);
  final screenshotDetector = ref.read(screenshotDetectProvider.notifier);
  try {
    //如果启用了截图复制，临时关闭
    screenshotDetector.stopListenScreenshot();
    final exInfo = await backupNotifier.restore(File(localFilePath), loadingController, backupTypes);
    dialog.close();
    if (!context.mounted) {
      return;
    }
    if (exInfo != null) {
      if (backupSource != .local) {
        File(localFilePath).delete();
      }
      if (exInfo.err is UserCancelBackup) {
        toast.warn(context, l10n.cancelled);
      } else {
        dialogManager.tips(context, title: l10n.importFailed, text: '$exInfo');
      }
    } else {
      dialogManager.tips(context, title: l10n.importSuccess, text: l10n.restoreRestartPrompt);
      //刷新设备、标签与历史记录数据
      final _ = await ref.refresh(deviceProvider.future);
      final _ = await ref.refresh(tagProvider.future);
      final historiesNotifier = ref.read(historiesProvider.notifier);
      await historiesNotifier.refresh();
      //刷新 latest
      final recorder = ref.read(historyRecorderProvider.notifier);
      await recorder.refreshLatest();
    }
  } catch (err, stack) {
    logger.error(_tag, '$err,$stack');
  } finally {
    dialog.close();
    //恢复截图复制
    screenshotDetector.startListenScreenshot();
  }
}
