import 'dart:async';

import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';

import 'base/empty_content.dart';
import 'dialogs/text_edit_dialog.dart';
import 'loading/loading.dart';

typedef FileListLoader = FutureOr<List<FileItem>> Function(String path);
typedef DirectoryCreator = Future<bool> Function(String currentPath, String name);
typedef ShouldShowUpLevel = bool Function(String currentPath);
typedef FileClickedCallback = void Function(FileItem file);

class FileItem {
  final String name;
  final bool isDirectory;
  final String? fullPath;

  FileItem({
    required this.name,
    required this.isDirectory,
    this.fullPath,
  });
}

class FileBrowser extends StatefulWidget {
  final FileListLoader onLoadFiles;
  final DirectoryCreator? onCreateDirectory;
  final ShouldShowUpLevel shouldShowUpLevel;
  final String initialPath;
  final FileClickedCallback? onFileClicked;

  const FileBrowser({
    super.key,
    required this.onLoadFiles,
    required this.shouldShowUpLevel,
    required this.initialPath,
    this.onCreateDirectory,
    this.onFileClicked,
  });

  @override
  State<FileBrowser> createState() => _FileBrowserState();
}

class _FileBrowserState extends State<FileBrowser> {
  late String _currentPath;
  List<FileItem> _files = [];
  bool _isLoading = false;
  static const tag = 'FileBrowser';

  @override
  void initState() {
    super.initState();
    _currentPath = widget.initialPath;
    _loadFiles();
  }

  Future<void> _loadFiles() async {
    setState(() => _isLoading = true);
    try {
      final files = await widget.onLoadFiles(_currentPath);
      setState(() => _files = files);
    } catch (e, stack) {
      logger.error(tag, 'Error loading files: $e', stack);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _onItemTap(FileItem item) {
    if (item.isDirectory) {
      setState(() {
        _currentPath = item.fullPath?.trimEnd(unixDirSeparate) ?? unixDirSeparate;
        if (!_currentPath.startsWith(unixDirSeparate)) {
          _currentPath = unixDirSeparate + _currentPath;
        }
      });
      _loadFiles();
    } else {
      widget.onFileClicked?.call(item);
    }
  }

  void _onUpLevelTap() {
    final pathParts = _currentPath.split(unixDirSeparate);
    if (pathParts.length > 1) {
      pathParts.removeLast();
      setState(() {
        _currentPath = pathParts.join(unixDirSeparate);
        if (_currentPath.isEmpty) {
          _currentPath = unixDirSeparate;
        }
      });
      _loadFiles();
    }
  }

  @override
  Widget build(BuildContext context) {
    final filesCount = widget.shouldShowUpLevel(_currentPath) ? _files.length + 1 : _files.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 显示当前路径
        Row(
          children: [
            Expanded(
              child: Text(
                '${l10n.current}: $_currentPath',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            if (widget.onCreateDirectory != null)
              TextButton(
                onPressed: () {
                  dialogManager.open(
                    context,
                    TextEditDialog(
                      title: l10n.createFolder,
                      labelText: l10n.folder,
                      initStr: '',
                      verify: (s) {
                        // 验证文件夹名称是否为空
                        if (s.isEmpty) {
                          return false;
                        }
                        if (s.length > 255) {
                          return false;
                        }
                        // 验证是否包含非法字符
                        final invalidChars = RegExp(r'[<>:"/\\|?*\x00-\x1F]');
                        if (invalidChars.hasMatch(s)) {
                          return false;
                        }
                        return true;
                      },
                      errorText: l10n.invalidFolderName,
                      okText: l10n.create,
                      onOk: (v) async {
                        try {
                          setState(() {
                            _isLoading = true;
                          });
                          final result = await widget.onCreateDirectory!.call(_currentPath, v);
                          if (!context.mounted) {
                            return;
                          }
                          if (!result) {
                            await dialogManager.tips(context, text: l10n.createFailed);
                            return;
                          } else {
                            await _loadFiles();
                          }
                        } catch (err, stack) {
                          logger.error(tag, err, stack);
                        } finally {
                          if (mounted) {
                            setState(() {
                              _isLoading = false;
                            });
                          }
                        }
                      },
                    ),
                  );
                },
                child: Row(
                  children: [
                    const Icon(
                      Icons.create_new_folder_outlined,
                      color: Colors.blueGrey,
                    ),
                    const SizedBox(width: 5),
                    Text(l10n.create),
                  ],
                ),
              ),
          ],
        ),
        // 文件列表
        Expanded(
          child: _isLoading
              ? const Loading(width: 32)
              : filesCount == 0
              ? const EmptyContent()
              : ListView.builder(
                  itemCount: filesCount,
                  itemBuilder: (context, index) {
                    // 第一项显示".."返回上一级
                    if (widget.shouldShowUpLevel(_currentPath) && index == 0) {
                      return CListRow(
                        icon: const Icon(Icons.folder),
                        onTap: _onUpLevelTap,
                        child: const Text('..'),
                      );
                    }

                    // 调整索引，因为第一项是".."
                    final fileIndex = widget.shouldShowUpLevel(_currentPath) ? index - 1 : index;
                    final file = _files[fileIndex];
                    return CListRow(
                      icon: Icon(
                        file.isDirectory ? Icons.folder : Icons.insert_drive_file,
                      ),
                      onTap: () => _onItemTap(file),
                      child: Text(file.name),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
