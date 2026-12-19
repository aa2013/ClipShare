import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/shared/models/history/search_filter.dart';

/// ASCII 大写字母 A 的码点。
const int _asciiUpperA = 0x41;

/// ASCII 大写字母 Z 的码点。
const int _asciiUpperZ = 0x5A;

/// ASCII 大写字母转小写时的码点偏移。
const int _asciiCaseOffset = 0x20;

/// 判断历史记录是否匹配搜索条件。
///
/// 判定规则与 HistoryDao.getHistoriesPageByWhere 的查询条件保持一致；
/// [tags] 为该记录当前持有的标签名集合，仅当条件包含标签时参与判定。
bool historyMatchesFilter(
  History history,
  SearchFilter filter, {
  Set<String> tags = const {},
}) {
  final content = filter.content;
  if (content.isNotEmpty && !_containsIgnoreAsciiCase(history.content, content)) {
    return false;
  }
  final typeValue = filter.type.value;
  if (typeValue.isNotEmpty && history.type != typeValue) {
    return false;
  }
  final startDate = filter.startDate;
  final endDate = filter.endDate;
  if (startDate.isNotEmpty && endDate.isNotEmpty) {
    if (history.time.compareTo('$startDate 00:00:00') < 0) {
      return false;
    }
    if (history.time.compareTo('$endDate 23:59:59.999999') > 0) {
      return false;
    }
  }
  if (filter.devIds.isNotEmpty && !filter.devIds.contains(history.devId)) {
    return false;
  }
  if (filter.appIds.isNotEmpty) {
    final source = history.source;
    if (source == null || !filter.appIds.contains(source)) {
      return false;
    }
  }
  if (filter.tags.isNotEmpty && !tags.any(filter.tags.contains)) {
    return false;
  }
  if (filter.onlyNoSync && history.sync) {
    return false;
  }
  if (filter.onlySynced && !history.sync) {
    return false;
  }
  return true;
}

/// 判断 [source] 是否包含 [pattern]，忽略 ASCII 字母大小写。
///
/// 与 SQLite LIKE 默认的大小写不敏感范围保持一致。
bool _containsIgnoreAsciiCase(String source, String pattern) {
  return _asciiLowerCase(source).contains(_asciiLowerCase(pattern));
}

/// 将字符串中的 ASCII 大写字母转为小写，其余字符保持不变。
String _asciiLowerCase(String input) {
  var changed = false;
  final units = input.codeUnits.toList(growable: false);
  for (var i = 0; i < units.length; i++) {
    final code = units[i];
    if (code >= _asciiUpperA && code <= _asciiUpperZ) {
      units[i] = code + _asciiCaseOffset;
      changed = true;
    }
  }
  return changed ? String.fromCharCodes(units) : input;
}
