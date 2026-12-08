import 'dart:convert';

import 'package:clipshare/core/settings/quick_bar/quick_bar_config.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_item_config.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_tone.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('默认配置为「全部」加可筛选内容类型', () {
    final config = QuickBarConfig.defaults;
    expect(config.items.first.isAll, isTrue);
    expect(
      config.normalizedItems().map((item) => item.key).toList(),
      [
        'all',
        for (final type in HistoryContentType.filterable)
          if (type != HistoryContentType.all) 'type:${type.value}',
      ],
    );
  });

  test('JSON 往返保留顺序、颜色覆盖与版本号', () {
    const config = QuickBarConfig(
      version: 20261208120000,
      items: [
        QuickBarItemConfig.all(),
        QuickBarItemConfig.forType(HistoryContentType.text, tone: QuickBarTone.info),
        QuickBarItemConfig.forTag('work', colorArgb: 0xFF112233),
      ],
    );
    final parsed = QuickBarConfig.tryParse(config.toString());
    expect(parsed, isNotNull);
    expect(parsed!.version, config.version);
    expect(parsed.toString(), config.toString());
  });

  test('旧数据缺失版本号时回退初始版本', () {
    final json = jsonEncode({
      'items': [
        {'type': 'Text'},
      ],
    });
    final parsed = QuickBarConfig.tryParse(json);
    expect(parsed, isNotNull);
    expect(parsed!.version, QuickBarConfig.initialVersion);
  });

  test('解析时补回「全部」、去重并丢弃非法项', () {
    final json = jsonEncode({
      'version': 1,
      'items': [
        {'tag': 'work'},
        {'tag': 'work'},
        {'type': 'Bogus'},
        {'type': 'RichText'},
        {'tag': ''},
        {'type': 'Text'},
      ],
    });
    final parsed = QuickBarConfig.tryParse(json);
    expect(parsed, isNotNull);
    expect(
      parsed!.normalizedItems().map((item) => item.key).toList(),
      ['all', 'tag:work', 'type:Text'],
    );
  });

  test('非法 JSON 返回 null', () {
    expect(QuickBarConfig.tryParse('not-json'), isNull);
  });

  test('条目全部非法时回退默认配置', () {
    final json = jsonEncode({
      'version': 1,
      'items': [
        {'type': 'Bogus'},
      ],
    });
    final parsed = QuickBarConfig.tryParse(json);
    expect(parsed, isNotNull);
    expect(parsed!.toString(), QuickBarConfig.defaults.toString());
  });
}
