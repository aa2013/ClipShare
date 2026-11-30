import 'package:clipshare/features/settings/enums/settings_search_key.dart';
import 'package:flutter/widgets.dart';

abstract interface class SettingEntry {
  bool get visible;

  String get searchId;

  List<SettingsSearchKey> get searchKeys;

  List<String> get searchAliases;

  Widget buildWithLayout({
    required BorderRadius borderRadius,
    required bool separate,
  });
}
