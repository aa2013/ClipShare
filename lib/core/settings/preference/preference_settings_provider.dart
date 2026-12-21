import 'package:clipshare/core/constants/default_settings_constants.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/settings/preference/preference_settings.dart';
import 'package:clipshare/shared/enums/tray/tray_menu_style.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'preference_settings_provider.g.dart';

@Riverpod(keepAlive: true)
Future<PreferenceSettings> preferenceSettings(Ref ref) async {
  final cfg = await ref.configDaoAsync;
  final rememberWindowSize = await cfg.getConfigByKey(.rememberWindowSize, false);
  final windowSize = await cfg.getConfigByKey(
    .windowSize,
    defaultWindowSize,
    convert: (value) {
      if (rememberWindowSize) {
        try {
          final [width, height] = value.split('x').map((e) => e.toDouble()).toList();
          return Size(width, height);
        } catch (_) {
          return defaultWindowSize;
        }
      }
      return defaultWindowSize;
    },
  );
  final showOnRecentTasks = await cfg.getConfigByKey(.showOnRecentTasks, true);
  final historyGrid = await cfg.getConfigByKey(.historyGrid, true);
  final quickBarOverlayAutoWidth = await cfg.getConfigByKey(.quickBarOverlayAutoWidth, false);
  final useTrayFlashingForConnection = await cfg.getConfigByKey(.useTrayFlashingForConnection, false);
  final recordHistoryDialogPosition = await cfg.getConfigByKey(.recordHistoryDialogPosition, false);
  final historyDialogPosition = await cfg.getConfigByKey(
    .historyDialogPosition,
    null,
    convert: (value) {
      if (value == '') {
        return null;
      }
      try {
        final [dx, dy] = value.split('x');
        return Offset(dx.toDouble(), dy.toDouble());
      } catch (_) {
        return null;
      }
    },
  );
  final historyWindowSize = await cfg.getConfigByKey(
    .historyWindowSize,
    null,
    convert: (value) {
      try {
        final [width, height] = value.split('x').map((e) => e.toDouble()).toList();
        return Size(width, height);
      } catch (_) {
        //ignored
      }
      return null;
    },
  );
  final rememberPopupWindowSize = await cfg.getConfigByKey(.rememberPopupWindowSize, false);
  final fileSenderWindowSize = await cfg.getConfigByKey(
    .fileSenderWindowSize,
    null,
    convert: (sizeStr) {
      try {
        final [width, height] = sizeStr.split('x').map((e) => e.toDouble()).toList();
        return Size(width, height);
      } catch (_) {
        //ignored
      }
      return null;
    },
  );
  final autoClosePopupOnBlur = await cfg.getConfigByKey(.autoClosePopupOnBlur, false);
  final closeOnSameHotKey = await cfg.getConfigByKey(.closeOnSameHotKey, false);
  final clickToPaste = await cfg.getConfigByKey(.clickToPaste, false);
  final trayMenuStyle = await cfg.getConfigByKey<TrayMenuStyle>(
    .trayMenuStyle,
    .appTheme,
    convert: TrayMenuStyle.parse,
  );
  final lastSqlEditContent = await cfg.getConfigByKey(.lastSqlEditContent, '');

  return PreferenceSettings(
    rememberWindowSize: rememberWindowSize,
    windowSize: windowSize,
    showOnRecentTasks: showOnRecentTasks,
    historyGrid: historyGrid,
    quickBarOverlayAutoWidth: quickBarOverlayAutoWidth,
    useTrayFlashingForConnection: useTrayFlashingForConnection,
    recordHistoryDialogPosition: recordHistoryDialogPosition,
    historyDialogPosition: historyDialogPosition,
    historyWindowSize: historyWindowSize,
    rememberPopupWindowSize: rememberPopupWindowSize,
    fileSenderWindowSize: fileSenderWindowSize,
    autoClosePopupOnBlur: autoClosePopupOnBlur,
    closeOnSameHotKey: closeOnSameHotKey,
    clickToPaste: clickToPaste,
    trayMenuStyle: trayMenuStyle,
    lastSqlEditContent: lastSqlEditContent,
  );
}
