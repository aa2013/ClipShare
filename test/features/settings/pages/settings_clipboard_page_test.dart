import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/services/clipboard/clipboard_service_provider.dart';
import 'package:clipshare/core/services/model_resource/enums/model_resource_id.dart';
import 'package:clipshare/core/services/model_resource/models/model_resource_status.dart';
import 'package:clipshare/core/services/model_resource/model_resource_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/features/settings/enums/settings_search_key.dart';
import 'package:clipshare/features/settings/pages/level2/settings_clipboard_page.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 记录隐私格式排除保存调用，隔离原生与配置写入。
class _FakeClipboardNotifier extends ClipboardNotifier {
  final saved = <bool>[];

  @override
  Future<void> build() async {}

  @override
  Future<void> setExcludeFormat(bool enabled) async {
    saved.add(enabled);
  }
}

void main() {
  late AppDatabase database;
  late ProviderContainer container;

  setUp(() async {
    l10n = AppLocalizationsEn();
    database = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(overrides: [
      appDbProvider.overrideWith((ref) async => database),
    ]);
    await container.read(appDbProvider.future);
  });

  tearDown(() async {
    container.dispose();
    await database.close();
  });

  /// 构造 OCR 模型检查结果，[installed] 决定必需文件是否存在。
  ModelResourceStatus ocrStatus(bool installed) {
    return ModelResourceStatus(
      resource: ModelResourceId.ppocr,
      dirPath: '/tmp/ppocr',
      files: [
        for (final name in ModelResourceId.ppocr.requiredFiles)
          ModelResourceFileStatus(name: name, exists: installed, size: installed ? 1 : 0),
      ],
    );
  }

  testWidgets('剪贴板设置条目与搜索 key 完整', (tester) async {
    await tester.runAsync(() => container.read(clipboardSettingsProvider.future));
    late List<SettingCard> cards;
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(home: Consumer(builder: (context, ref, child) {
        // 直接检查完整条目集合，包含被当前平台隐藏的设置。
        cards = const SettingsClipboardPage().buildSettingEntries(context, ref).cast<SettingCard>();
        return const SizedBox();
      })),
    ));
    expect(cards, hasLength(5));
    final keys = cards.expand((card) => card.searchKeys).toList();
    expect(keys, contains(SettingsSearchKey.clipboardSettingsSourceRecordTitle));
    expect(keys, containsAll([SettingsSearchKey.autoOcrImageTitle, SettingsSearchKey.autoOcrImageDesc]));
  });

  testWidgets('隐私格式排除开关委托剪贴板服务保存，不在页面重复写库', (tester) async {
    final fakeClipboard = _FakeClipboardNotifier();
    final pageContainer = ProviderContainer(overrides: [
      appDbProvider.overrideWith((ref) async => database),
      clipboardProvider.overrideWith(() => fakeClipboard),
    ]);
    addTearDown(pageContainer.dispose);
    await tester.runAsync(() async {
      await pageContainer.read(appDbProvider.future);
      await pageContainer.read(clipboardSettingsProvider.future);
    });

    late SettingCard excludeCard;
    await tester.pumpWidget(UncontrolledProviderScope(
      container: pageContainer,
      child: MaterialApp(home: Consumer(builder: (context, ref, child) {
        final cards = const SettingsClipboardPage().buildSettingEntries(context, ref).cast<SettingCard>();
        excludeCard = cards.firstWhere(
          (card) => card.searchKeys.contains(SettingsSearchKey.excludePrivateFormat),
        );
        return const SizedBox();
      })),
    ));

    final boolCard = excludeCard as SettingCard<bool>;
    final switchWidget = boolCard.action!(false) as CSwitch;
    await tester.runAsync(() async {
      await switchWidget.onChanged!(true);
    });

    expect(fakeClipboard.saved, [true]);
    final saved = await tester.runAsync(() => database.configDao.getConfig('excludeFormat'));
    expect(saved, isNull);
  });

  /// 取指定搜索 key 对应的设置项。
  Future<SettingCard> buildCard(
    WidgetTester tester,
    ProviderContainer pageContainer,
    SettingsSearchKey key,
  ) async {
    late SettingCard target;
    await tester.pumpWidget(UncontrolledProviderScope(
      container: pageContainer,
      child: MaterialApp(home: Consumer(builder: (context, ref, child) {
        final cards = const SettingsClipboardPage().buildSettingEntries(context, ref).cast<SettingCard>();
        target = cards.firstWhere((card) => card.searchKeys.contains(key));
        return const SizedBox();
      })),
    ));
    return target;
  }

  testWidgets('模型已安装时开启图片自动识别会写入配置', (tester) async {
    final pageContainer = ProviderContainer(overrides: [
      appDbProvider.overrideWith((ref) async => database),
      modelResourceStatusProvider(ModelResourceId.ppocr).overrideWith((ref) async => ocrStatus(true)),
    ]);
    addTearDown(pageContainer.dispose);
    await tester.runAsync(() async {
      await pageContainer.read(appDbProvider.future);
      await pageContainer.read(clipboardSettingsProvider.future);
    });
    final card = await buildCard(tester, pageContainer, SettingsSearchKey.autoOcrImageTitle);

    final boolCard = card as SettingCard<bool>;
    final switchWidget = boolCard.action!(false) as CSwitch;
    final result = await tester.runAsync(() async => switchWidget.onChanged!(true));
    expect(result, isTrue);
    final saved = await tester.runAsync(() => database.configDao.getConfig('autoOcrImage'));
    expect(saved, 'true');
  });

  testWidgets('模型未安装时开启图片自动识别被拒绝且不写配置', (tester) async {
    final pageContainer = ProviderContainer(overrides: [
      appDbProvider.overrideWith((ref) async => database),
      modelResourceStatusProvider(ModelResourceId.ppocr).overrideWith((ref) async => ocrStatus(false)),
    ]);
    addTearDown(pageContainer.dispose);
    await tester.runAsync(() async {
      await pageContainer.read(appDbProvider.future);
      await pageContainer.read(clipboardSettingsProvider.future);
    });
    final card = await buildCard(tester, pageContainer, SettingsSearchKey.autoOcrImageTitle);

    final boolCard = card as SettingCard<bool>;
    final switchWidget = boolCard.action!(false) as CSwitch;
    final result = await tester.runAsync(() async => switchWidget.onChanged!(true));
    expect(result, isFalse);
    final saved = await tester.runAsync(() => database.configDao.getConfig('autoOcrImage'));
    expect(saved, isNull);
  });
}
