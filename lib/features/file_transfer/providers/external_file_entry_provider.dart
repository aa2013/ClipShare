import 'dart:async';

import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/platform/android/android_external_file_receive_provider.dart';
import 'package:clipshare/core/platform/desktop/selection/desktop_selected_files_provider.dart';
import 'package:clipshare/features/file_transfer/providers/send_compose_provider.dart';
import 'package:clipshare/features/file_transfer/utils/pending_file_resolver.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/models/drop/external_files_event.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'external_file_entry_provider.g.dart';

@Riverpod(keepAlive: true)
class ExternalFileEntryNotifier extends _$ExternalFileEntryNotifier {
  static const tag = 'ExternalFileEntryNotifier';

  AndroidExternalFileReceiveNotifier get _receiver => ref.read(androidExternalFileReceiveProvider.notifier);

  DesktopSelectedFilesNotifier get _desktopReceiver => ref.read(desktopSelectedFilesProvider.notifier);

  SendComposeNotifier get _sendCompose => ref.read(sendComposeProvider.notifier);

  @override
  void build() {
    unawaited(_consumeAndroid());
    unawaited(_consumeDesktop());
  }

  /// 消费 Android 系统分享/打开文件事件批次
  Future<void> _consumeAndroid() async {
    final events = _receiver.events;
    await for (final event in events) {
      await _handleEvent(event);
    }
  }

  /// 消费桌面热键选区事件批次
  Future<void> _consumeDesktop() async {
    final events = _desktopReceiver.events;
    await for (final event in events) {
      await _handleEvent(event);
    }
  }

  /// 单条事件异常隔离，避免消费循环中断
  Future<void> _handleEvent(ExternalFilesEvent event) async {
    try {
      await _forward(event);
    } catch (err, stack) {
      logger.error(tag, err, stack);
    }
  }

  /// 解析外部文件并进入待发送流程；来源决定是否打开首页发送遮罩
  Future<void> _forward(ExternalFilesEvent event) async {
    final result = await resolvePendingFiles(event.files);
    if (result.failedCount > 0) {
      final context = navigatorKey.currentContext;
      if (context != null && context.mounted) {
        toast.warn(context, l10n.failedToLoad);
      }
    }
    if (result.files.isEmpty) {
      return;
    }
    _sendCompose.addFiles(result.files);
    if (event.source == .androidSystem) {
      _sendCompose.openOverlay();
    }
  }
}
