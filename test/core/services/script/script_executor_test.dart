import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/tables/script.dart';
import 'package:clipshare/core/services/script/script_executor.dart';
import 'package:clipshare/features/history/providers/history_script_override_provider.dart';
import 'package:clipshare/features/rules/enums/rules_page_tab.dart';
import 'package:clipshare/features/rules/providers/rules_page_tab_provider.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/models/script/script_item.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 构造测试用历史记录。
History _history({
  int id = 1,
  String content = 'hello',
  String type = 'Text',
  String? extracted,
}) {
  return History(
    id: id,
    uid: 1,
    time: '2026-01-01 00:00:00',
    content: content,
    extracted: extracted,
    type: type,
    devId: 'self',
    top: false,
    sync: true,
    size: content.length,
  );
}

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  group('parseScriptOutput', () {
    test('解析合法输出与 persist 标记', () {
      final result = parseScriptOutput(
        '{"content":"ok","extracted":"e","persist":true}',
        type: .text,
      );

      expect(result.success, isTrue);
      expect(result.output!.content, 'ok');
      expect(result.output!.hasExtracted, isTrue);
      expect(result.output!.extracted, 'e');
      expect(result.output!.persist, isTrue);
    });

    test('省略 persist 时按临时结果显示', () {
      final result = parseScriptOutput(
        '{"content":"ok"}',
        type: .text,
      );

      expect(result.success, isTrue);
      expect(result.output!.persist, isFalse);
      expect(result.output!.hasExtracted, isFalse);
    });

    test('空 extracted 视为清除提取内容', () {
      final result = parseScriptOutput(
        '{"content":"ok","extracted":""}',
        type: .text,
      );

      expect(result.success, isTrue);
      expect(result.output!.hasExtracted, isTrue);
      expect(result.output!.extracted, isNull);
    });

    test('允许返回当前历史类型 name 或 value', () {
      expect(
        parseScriptOutput(
          '{"type":"text","content":"a"}',
          type: .text,
        ).success,
        isTrue,
      );
      expect(
        parseScriptOutput(
          '{"type":"Sms","content":"a"}',
          type: .sms,
        ).success,
        isTrue,
      );
    });

    test('修改历史类型时拒绝', () {
      final result = parseScriptOutput(
        '{"type":"Sms","content":"a"}',
        type: .text,
      );

      expect(result.success, isFalse);
      expect(result.errorMsg, l10n.scriptTypeImmutable);
    });

    test('字段类型非法时拒绝', () {
      expect(
        parseScriptOutput('[]', type: .text).errorMsg,
        l10n.scriptInvalidResult,
      );
      expect(
        parseScriptOutput('{"content":1}', type: .text).errorMsg,
        l10n.scriptContentInvalid,
      );
      expect(
        parseScriptOutput('{"content":"a","persist":"yes"}', type: .text).errorMsg,
        l10n.scriptPersistInvalid,
      );
      expect(
        parseScriptOutput('{"content":"a","extracted":1}', type: .text).errorMsg,
        l10n.scriptInvalidResult,
      );
    });

    test('通知类历史要求 content 为 JSON 对象', () {
      expect(
        parseScriptOutput(
          '{"content":"{\\"title\\":\\"t\\",\\"content\\":\\"body\\"}"}',
          type: .notification,
        ).success,
        isTrue,
      );
      expect(
        parseScriptOutput(
          '{"content":"not-json"}',
          type: .notification,
        ).errorMsg,
        l10n.scriptNotificationContentInvalid,
      );
    });
  });

  test('buildScriptParams 仅携带只读历史快照', () {
    final params = buildScriptParams(
      _history(content: 'abc', extracted: 'ex'),
    );

    expect(params, {
      'id': 1,
      'type': 'text',
      'content': 'abc',
      'extracted': 'ex',
      'source': null,
    });
  });

  test('脚本类型编解码与开放范围', () {
    const types = {HistoryContentType.text, HistoryContentType.sms};
    final encoded = encodeScriptTypes(types);
    expect(parseScriptTypes(encoded), types);
    expect(HistoryContentType.image.scriptSupported, isFalse);
    expect(HistoryContentType.file.scriptSupported, isFalse);
    expect(HistoryContentType.text.scriptSupported, isTrue);
  });

  test('ScriptItem 校验与可用性判断', () {
    final item = ScriptItem(
      id: 1,
      name: 'trim',
      description: '',
      supportedTypes: {HistoryContentType.text},
      scriptContent: 'return { content = params.content }',
      enabled: true,
      order: 1,
      version: 1,
    );

    expect(item.validate(), isNull);
    expect(item.supportsType(.text), isTrue);
    expect(item.supportsType(.sms), isFalse);
    expect(item.supportsType(.image), isFalse);

    item.enabled = false;
    expect(item.supportsType(.text), isFalse);

    item.enabled = true;
    item.name = '  ';
    expect(item.validate(), l10n.scriptNameRequired);
    item.name = 'trim';
    item.supportedTypes = {HistoryContentType.image};
    expect(item.validate(), l10n.scriptSupportedTypesRequired);
    item.supportedTypes = {HistoryContentType.text};
    item.scriptContent = ' ';
    expect(item.validate(), l10n.scriptContentRequired);
  });

  test('临时结果覆盖合并保留最新元数据', () {
    final origin = _history(content: 'new-meta');
    final override = _history(content: 'temp', id: 1).copyWith(
      top: false,
      size: 4,
    );
    final merged = applyHistoryScriptOverride(origin, override);

    expect(merged.content, 'temp');
    expect(merged.size, 4);
    expect(merged.time, origin.time);
    expect(applyHistoryScriptOverride(origin, null), same(origin));
  });

  test('临时覆盖状态源支持写入、批量移除与清空', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.listen(historyScriptOverridesProvider, (_, __) {});
    final notifier = container.read(historyScriptOverridesProvider.notifier);

    notifier.setOverride(_history(id: 1, content: 'a'));
    notifier.setOverride(_history(id: 2, content: 'b'));
    expect(container.read(historyScriptOverridesProvider).keys, [1, 2]);

    notifier.removeOverrides([1, 3]);
    expect(container.read(historyScriptOverridesProvider).keys, [2]);

    notifier.removeOverride(2);
    expect(container.read(historyScriptOverridesProvider), isEmpty);
  });

  test('规则页签状态源保存指定页签', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.listen(rulesPageTabProvider, (_, __) {});

    expect(container.read(rulesPageTabProvider), RulesPageTab.rules);
    container.read(rulesPageTabProvider.notifier).set(.scripts);
    expect(container.read(rulesPageTabProvider), RulesPageTab.scripts);
  });
}
