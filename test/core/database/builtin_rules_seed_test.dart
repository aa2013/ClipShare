import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_tables.dart';
import 'package:clipshare/scripts/lua/builtin_rules.dart';
import 'package:clipshare/shared/enums/rule/rule_content_type.dart';
import 'package:clipshare/shared/enums/rule/rule_trigger.dart';
// drift 也导出 isNotNull 常量，与 matcher 重名，这里只取构造与插入所需符号
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// 打开内存库并完成建表与内置规则写入。
Future<AppDatabase> _openSeededDatabase() async {
  final db = AppDatabase(NativeDatabase.memory());
  // 首次查询触发 onCreate，其中已写入内置规则
  await db.ruleDao.count();
  return db;
}

/// 构造与内置规则同 id、但内容不同的规则，用于验证迁移不覆盖用户数据。
Rule _userEditedBuiltinRule() {
  return Rule(
    id: builtinSensitiveFilterRuleId,
    name: 'user edited',
    platforms: 'android',
    sources: '',
    trigger: RuleTrigger.onCopy.name,
    type: RuleContentType.script.name,
    regexMain: '',
    regexAllowExtractData: false,
    regexExtractedContent: '',
    regexAllowAddTag: false,
    regexTags: '',
    regexIsSyncDisabled: false,
    regexIsFinalRule: false,
    scriptLanguage: 'lua',
    scriptContent: '-- user edited',
    version: 20240101000000,
    enabled: false,
    order: 1,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('内置规则写入', () {
    test('新建数据库后内置敏感内容过滤规则存在且字段符合预期', () async {
      final db = await _openSeededDatabase();
      addTearDown(db.close);

      final rule = await db.ruleDao.getById(builtinSensitiveFilterRuleId);
      expect(rule, isNotNull);
      expect(rule!.type, RuleContentType.script.name);
      expect(rule.trigger, RuleTrigger.onCopy.name);
      expect(rule.scriptLanguage, 'lua');
      expect(rule.scriptContent, luaBuiltinSensitiveFilterRule);
      expect(rule.enabled, isTrue);
      expect(rule.sources, isEmpty);
      // 全部平台生效
      expect(rule.platforms.split(','), hasLength(5));
    });

    test('内置规则名按系统语言兜底写入', () async {
      final db = await _openSeededDatabase();
      addTearDown(db.close);

      final rule = await db.ruleDao.getById(builtinSensitiveFilterRuleId);
      expect(rule!.name, isNotEmpty);
    });

    test('重复执行种子不产生重复行', () async {
      final db = await _openSeededDatabase();
      addTearDown(db.close);

      final before = await db.ruleDao.count();
      await db.seedBuiltinRules();
      final after = await db.ruleDao.count();
      expect(after, before);
    });

    test('同 id 规则已存在时种子不覆盖用户修改', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      // 先建表（onCreate 会写入内置规则），再覆盖为用户修改后的版本
      await db.ruleDao.count();
      await db.ruleDao.updateRule(_userEditedBuiltinRule());

      await db.seedBuiltinRules();

      final rule = await db.ruleDao.getById(builtinSensitiveFilterRuleId);
      expect(rule!.name, 'user edited');
      expect(rule.scriptContent, '-- user edited');
      expect(rule.enabled, isFalse);
      expect(await db.ruleDao.count(), 1);
    });
  });

  group('规则计数排除内置规则', () {
    test('excludeIds 排除内置规则后计数为 0', () async {
      final db = await _openSeededDatabase();
      addTearDown(db.close);

      expect(await db.ruleDao.count(), 1);
      expect(await db.ruleDao.count(excludeIds: [builtinSensitiveFilterRuleId]), 0);
    });

    test('用户自建规则不受排除影响', () async {
      final db = await _openSeededDatabase();
      addTearDown(db.close);

      await db.into(db.rules).insert(
        RulesCompanion.insert(
          id: const Value(100),
          name: 'user rule',
          platforms: 'android',
          sources: '',
          trigger: RuleTrigger.onCopy.name,
          type: RuleContentType.regex.name,
          regexMain: '.+',
          regexAllowExtractData: false,
          regexExtractedContent: '',
          regexAllowAddTag: false,
          regexTags: '',
          regexIsSyncDisabled: false,
          regexIsFinalRule: false,
          scriptLanguage: 'lua',
          scriptContent: '',
          version: 1,
          enabled: true,
          order: 2,
        ),
      );

      expect(await db.ruleDao.count(excludeIds: [builtinSensitiveFilterRuleId]), 1);
    });
  });
}
