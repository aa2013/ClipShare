import 'package:clipshare/features/home/providers/navigation_provider.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('设置导航项带专用 key 供弹窗入口识别', () {
    l10n = AppLocalizationsEn();
    final container = ProviderContainer(overrides: [
      appLocalizationsProvider.overrideWithValue(AppLocalizationsEn()),
    ]);
    addTearDown(container.dispose);
    final items = container.read(homeNavigationItemsProvider);
    final settings = items.where((item) => item.key == settingsNavItemKey).toList();
    expect(settings, hasLength(1));
    expect(settings.single.label, l10n.appSettings);
  });
}
