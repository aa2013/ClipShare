import 'package:clipshare/core/settings/quick_bar/quick_bar_item_config.dart';
import 'package:clipshare/features/home/utils/quick_bar_filter.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/models/history/search_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('applyQuickBarItemFilter', () {
    test('选择类型条目时清空标签', () {
      final filter = SearchFilter(
        type: HistoryContentType.image,
        tags: {'work'},
      );

      final next = applyQuickBarItemFilter(
        filter,
        const QuickBarItemConfig.forType(HistoryContentType.text),
      );

      expect(next.type, HistoryContentType.text);
      expect(next.tags, isEmpty);
    });

    test('选择标签条目时类型回到全部且只保留该标签', () {
      final filter = SearchFilter(
        type: HistoryContentType.image,
        tags: {'work', 'life'},
      );

      final next = applyQuickBarItemFilter(
        filter,
        const QuickBarItemConfig.forTag('life'),
      );

      expect(next.type, HistoryContentType.all);
      expect(next.tags, {'life'});
    });

    test('选择「全部」时清空类型与标签并保留其他条件', () {
      final filter = SearchFilter(
        type: HistoryContentType.image,
        tags: {'work'},
        devIds: {'device-1'},
        onlySynced: true,
      );

      final next = applyQuickBarItemFilter(
        filter,
        const QuickBarItemConfig.all(),
      );

      expect(next.type, HistoryContentType.all);
      expect(next.tags, isEmpty);
      expect(next.devIds, {'device-1'});
      expect(next.onlySynced, isTrue);
    });
  });

  group('isQuickBarItemActive', () {
    test('单选类型条目时仅该类型激活', () {
      final filter = SearchFilter(type: HistoryContentType.text);

      expect(
        isQuickBarItemActive(
          const QuickBarItemConfig.forType(HistoryContentType.text),
          filter,
        ),
        isTrue,
      );
      expect(
        isQuickBarItemActive(
          const QuickBarItemConfig.forType(HistoryContentType.image),
          filter,
        ),
        isFalse,
      );
      expect(
        isQuickBarItemActive(const QuickBarItemConfig.all(), filter),
        isFalse,
      );
    });

    test('单选标签条目时仅该标签激活', () {
      final filter = SearchFilter(tags: {'work'});

      expect(
        isQuickBarItemActive(const QuickBarItemConfig.forTag('work'), filter),
        isTrue,
      );
      expect(
        isQuickBarItemActive(const QuickBarItemConfig.forTag('life'), filter),
        isFalse,
      );
      expect(
        isQuickBarItemActive(const QuickBarItemConfig.all(), filter),
        isFalse,
      );
    });

    test('类型与标签同时存在时类型和标签条目均不激活', () {
      final filter = SearchFilter(
        type: HistoryContentType.text,
        tags: {'work'},
      );

      expect(
        isQuickBarItemActive(
          const QuickBarItemConfig.forType(HistoryContentType.text),
          filter,
        ),
        isFalse,
      );
      expect(
        isQuickBarItemActive(const QuickBarItemConfig.forTag('work'), filter),
        isFalse,
      );
    });

    test('多标签筛选时标签条目均不激活', () {
      final filter = SearchFilter(tags: {'work', 'life'});

      expect(
        isQuickBarItemActive(const QuickBarItemConfig.forTag('work'), filter),
        isFalse,
      );
      expect(
        isQuickBarItemActive(const QuickBarItemConfig.forTag('life'), filter),
        isFalse,
      );
    });

    test('无类型与标签筛选时仅「全部」激活', () {
      final filter = SearchFilter();

      expect(
        isQuickBarItemActive(const QuickBarItemConfig.all(), filter),
        isTrue,
      );
      expect(
        isQuickBarItemActive(
          const QuickBarItemConfig.forType(HistoryContentType.text),
          filter,
        ),
        isFalse,
      );
    });
  });
}
