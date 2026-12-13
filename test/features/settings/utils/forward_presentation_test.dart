import 'package:clipshare/core/settings/forward/forward_server_status.dart';
import 'package:clipshare/features/settings/utils/forward_presentation.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  test('未配置方式或未启用时显示未启用并使用中性色', () {
    expect(
      forwardOverviewStatusText(way: .none, enabled: true, status: .connected),
      'Off',
    );
    expect(
      forwardOverviewStatusText(way: .server, enabled: false, status: .connected),
      'Off',
    );
    expect(
      forwardOverviewStatusColor(way: .none, enabled: true, status: .connected),
      Colors.blueGrey,
    );
  });

  test('启用后显示中转状态并跟随状态色', () {
    expect(
      forwardOverviewStatusText(way: .server, enabled: true, status: .connected),
      'Connected',
    );
    expect(
      forwardOverviewStatusColor(way: .webdav, enabled: true, status: .connecting),
      ForwardServerStatus.connecting.color,
    );
  });
}
