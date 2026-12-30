import 'package:clipshare/shared/enums/rule/rule_script_language.dart';
import 'package:clipshare/shared/models/history/module.dart';
import 'package:clipshare/shared/models/history/op_method.dart';
import 'package:drift/drift.dart';

/// 数据库物理结构版本
const int dbSchemaVersion = 13;

/// 内置「默认链接标签」规则的固定 id。
///
/// 旧标签规则迁移时按该 id 复写同一条规则，保证多设备升级后指向同一记录。
const int builtinDefaultTagRuleId = 2061101839524896768;

/// 内置「敏感内容过滤」规则的固定 id。
///
/// 内置规则以固定 id 落库，迁移时用 `INSERT OR IGNORE` 保证只写入一次，
/// 用户删除后不会因再次升级而复活。取值需与 [builtinDefaultTagRuleId] 区分。
const int builtinSensitiveFilterRuleId = 2061101839524896769;

/// 历史列表和清理页的默认分页大小。
const int historyPageSize = 100;

/// 操作记录批量同步的默认分页大小。
const int operationRecordPageSize = 1000;

/// 历史标签持有状态视图名
const String vHistoryTagHoldViewName = 'VHistoryTagHold';

@DataClassName('Config')
class Configs extends Table {
  @override
  String get tableName => 'Config';

  TextColumn get key => text()();

  TextColumn get value => text()();

  IntColumn get uid => integer()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

@DataClassName('Device')
class Devices extends Table {
  @override
  String get tableName => 'Device';

  TextColumn get guid => text()();

  TextColumn get devName => text().named('devName')();

  IntColumn get uid => integer()();

  TextColumn get customName => text().named('customName').nullable()();

  TextColumn get type => text()();

  TextColumn get address => text().nullable()();

  TextColumn get internalAddress => text().named('internalAddress').nullable()();

  BoolColumn get isPaired => boolean().named('isPaired')();

  @override
  Set<Column<Object>> get primaryKey => {guid};
}

@DataClassName('History')
@TableIndex(name: 'index_History_devId', columns: {#devId})
@TableIndex(name: 'index_History_devId_source', columns: {#devId, #source})
class Histories extends Table {
  @override
  String get tableName => 'History';

  IntColumn get id => integer()();

  IntColumn get uid => integer()();

  TextColumn get time => text()();

  TextColumn get content => text()();

  TextColumn get extracted => text().nullable()();

  TextColumn get type => text()();

  TextColumn get devId => text().named('devId')();

  BoolColumn get top => boolean()();

  BoolColumn get sync => boolean()();

  IntColumn get size => integer()();

  TextColumn get updateTime => text().named('updateTime').nullable()();

  TextColumn get source => text().nullable()();

  /// 图片文字识别结果；为空表示未识别或无文字。
  ///
  /// 只由采集端产生，语义上只增只改不删除：同步对端收到空值时不覆盖本地已有文本。
  TextColumn get ocrText => text().named('ocrText').nullable()();

  /// 识别结果的文字布局 JSON，供预览页在图片上按字符选字。
  ///
  /// 与 [ocrText] 同批写入，是纯展示派生数据：缺失或解析失败时只失去选字能力，
  /// 文本搜索与复制不受影响；同步语义与 [ocrText] 一致，不参与删除。
  TextColumn get ocrData => text().named('ocrData').nullable()();

  /// 历史记录使用业务侧分配的 id 作为主键，不启用自增。
  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('User')
@Deprecated('no longer use')
class Users extends Table {
  @override
  String get tableName => 'User';

  IntColumn get id => integer().nullable()();

  TextColumn get account => text()();

  TextColumn get password => text()();

  TextColumn get type => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('OperationSync')
class OperationSyncs extends Table {
  @override
  String get tableName => 'OperationSync';

  IntColumn get opId => integer().named('opId')();

  TextColumn get devId => text().named('devId')();

  IntColumn get uid => integer()();

  TextColumn get time => text()();

  @override
  Set<Column<Object>> get primaryKey => {opId, devId, uid};
}

@DataClassName('HistoryTag')
@TableIndex(name: 'index_HistoryTag_tagName_hisId', columns: {#tagName, #hisId}, unique: true)
class HistoryTags extends Table {
  @override
  String get tableName => 'HistoryTag';

  IntColumn get id => integer()();

  TextColumn get tagName => text().named('tagName')();

  IntColumn get hisId => integer().named('hisId')();

  /// 标签记录使用业务侧分配的 id 作为主键，不启用自增。
  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('OperationRecord')
@TableIndex(name: 'index_OperationRecord_uid_module_method', columns: {#uid, #module, #method})
@TableIndex(name: 'index_OperationRecord_moduleEn_method', columns: {#moduleEn, #method})
class OperationRecords extends Table {
  @override
  String get tableName => 'OperationRecord';

  IntColumn get id => integer()();

  IntColumn get uid => integer()();

  TextColumn get devId => text().named('devId')();

  TextColumn get module => text().map(const ModuleTypeConverter())();

  TextColumn get moduleEn => text().named('moduleEn').nullable()();

  TextColumn get method => text().map(const OpMethodTypeConverter())();

  TextColumn get data => text()();

  TextColumn get time => text()();

  BoolColumn get storageSync => boolean().named('storageSync').nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('AppInfo')
@TableIndex(name: 'index_AppInfo_appId_devId', columns: {#appId, #devId}, unique: true)
class AppInfos extends Table {
  @override
  String get tableName => 'AppInfo';

  IntColumn get id => integer()();

  TextColumn get appId => text().named('appId')();

  TextColumn get devId => text().named('devId')();

  TextColumn get name => text()();

  TextColumn get iconB64 => text().named('iconB64')();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('Rule')
class Rules extends Table {
  @override
  String get tableName => 'Rule';

  IntColumn get id => integer()();

  TextColumn get name => text()();

  TextColumn get platforms => text()();

  TextColumn get sources => text()();

  TextColumn get trigger => text()();

  TextColumn get type => text()();

  TextColumn get regexWhiteBlackMode => text().named('regexWhiteBlackMode').nullable()();

  TextColumn get regexMain => text().named('regexMain')();

  BoolColumn get regexAllowExtractData => boolean().named('regexAllowExtractData')();

  TextColumn get regexExtractedContent => text().named('regexExtractedContent')();

  BoolColumn get regexAllowAddTag => boolean().named('regexAllowAddTag')();

  TextColumn get regexTags => text().named('regexTags')();

  BoolColumn get regexIsSyncDisabled => boolean().named('regexIsSyncDisabled')();

  BoolColumn get regexIsFinalRule => boolean().named('regexIsFinalRule')();

  TextColumn get scriptLanguage => text().named('scriptLanguage')();

  TextColumn get scriptContent => text().named('scriptContent')();

  IntColumn get version => integer()();

  BoolColumn get enabled => boolean()();

  IntColumn get order => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('ScriptModule')
class ScriptModules extends Table {
  @override
  String get tableName => 'ScriptModule';

  TextColumn get moduleName => text().named('moduleName')();

  TextColumn get displayName => text().named('displayName')();

  TextColumn get language => text().map(const RuleScriptLanguageConverter())();

  TextColumn get source => text()();

  IntColumn get version => integer()();

  @override
  Set<Column<Object>> get primaryKey => {moduleName};
}

@DataClassName('Script')
class Scripts extends Table {
  @override
  String get tableName => 'Script';

  IntColumn get id => integer()();

  TextColumn get name => text()();

  TextColumn get description => text()();

  /// 逗号分隔的 HistoryContentType.value 列表。
  TextColumn get supportedTypes => text().named('supportedTypes')();

  TextColumn get scriptContent => text().named('scriptContent')();

  BoolColumn get enabled => boolean()();

  IntColumn get order => integer()();

  IntColumn get version => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('PendingStorageAck')
class PendingStorageAcks extends Table {
  @override
  String get tableName => 'PendingStorageAck';

  IntColumn get opId => integer().named('opId')();

  TextColumn get targetDevId => text().named('targetDevId')();

  @override
  Set<Column<Object>> get primaryKey => {opId, targetDevId};
}

/// 操作方法枚举到旧 TEXT 字段的转换器。
class OpMethodTypeConverter extends TypeConverter<OpMethod, String> {
  const OpMethodTypeConverter();

  @override
  OpMethod fromSql(String fromDb) {
    return .getValue(fromDb);
  }

  @override
  String toSql(OpMethod value) {
    return value.name;
  }
}

/// 操作模块枚举到旧 TEXT 字段的转换器。
class ModuleTypeConverter extends TypeConverter<Module, String> {
  const ModuleTypeConverter();

  @override
  Module fromSql(String fromDb) {
    return .getValue(fromDb);
  }

  @override
  String toSql(Module value) {
    return value.moduleName;
  }
}

/// 脚本语言枚举到旧 TEXT 字段的转换器。
class RuleScriptLanguageConverter extends TypeConverter<RuleScriptLanguage, String> {
  const RuleScriptLanguageConverter();

  @override
  RuleScriptLanguage fromSql(String fromDb) {
    return .getValue(fromDb);
  }

  @override
  String toSql(RuleScriptLanguage value) {
    return value.name;
  }
}
