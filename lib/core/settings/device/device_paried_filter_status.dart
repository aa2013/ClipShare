import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:flutter/material.dart';

enum DevicePairedStatusFilter {
  all,
  online,
  offline
  ;

  IconData get icon {
    switch (this) {
      case DevicePairedStatusFilter.all:
        return Icons.all_inclusive;
      case DevicePairedStatusFilter.online:
        return Icons.wifi_outlined;
      case DevicePairedStatusFilter.offline:
        return Icons.wifi_off_outlined;
    }
  }

  String get label {
    switch (this) {
      case DevicePairedStatusFilter.all:
        return l10n.all;
      case DevicePairedStatusFilter.online:
        return l10n.online;
      case DevicePairedStatusFilter.offline:
        return l10n.offline;
    }
  }

  static DevicePairedStatusFilter parse(String value) => DevicePairedStatusFilter.values.firstWhere(
    (e) => e.name.toUpperCase() == value.toUpperCase(),
    orElse: () {
      logger.debug('DevicePairedStatusFilter', "key '$value' unknown");
      return DevicePairedStatusFilter.all;
    },
  );
}
