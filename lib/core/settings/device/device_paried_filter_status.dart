import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:material_ui/material_ui.dart';

enum DevicePairedStatusFilter {
  all,
  online,
  offline
  ;

  IconData get icon {
    switch (this) {
      case .all:
        return Icons.all_inclusive;
      case .online:
        return Icons.wifi_outlined;
      case .offline:
        return Icons.wifi_off_outlined;
    }
  }

  String get label {
    switch (this) {
      case .all:
        return l10n.all;
      case .online:
        return l10n.online;
      case .offline:
        return l10n.offline;
    }
  }

  static DevicePairedStatusFilter parse(String value) => DevicePairedStatusFilter.values.firstWhere(
    (e) => e.name.toUpperCase() == value.toUpperCase(),
    orElse: () {
      logger.debug('DevicePairedStatusFilter', "key '$value' unknown");
      return .all;
    },
  );
}
