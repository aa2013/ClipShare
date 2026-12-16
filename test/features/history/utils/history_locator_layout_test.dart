import 'package:clipshare/features/history/utils/history_locator_layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('单列两侧均取满预算', () {
    final window = historyLocatorInitialWindow(
      baseCount: 50,
      columns: 1,
      targetColumn: 0,
    );

    expect(window.newer, 50);
    expect(window.older, 50);
  });

  test('两列目标位于行尾时更新侧保持同列、更早侧取满预算', () {
    final window = historyLocatorInitialWindow(
      baseCount: 50,
      columns: 2,
      targetColumn: 1,
    );

    expect(window.newer, 49);
    expect(window.older, 50);
    expect(window.newer % 2, 1);
    expect((window.newer + 1 + window.older) % 2, 0);
  });

  test('两列目标位于行首时更新侧取满预算、更早侧补完整行', () {
    final window = historyLocatorInitialWindow(
      baseCount: 50,
      columns: 2,
      targetColumn: 0,
    );

    expect(window.newer, 50);
    expect(window.older, 49);
    expect(window.newer % 2, 0);
    expect((window.newer + 1 + window.older) % 2, 0);
  });

  test('多列时两侧共同保持目标列且加载窗口两端收在整行', () {
    for (var columns = 2; columns <= 5; columns++) {
      for (var targetColumn = 0; targetColumn < columns; targetColumn++) {
        final window = historyLocatorInitialWindow(
          baseCount: 50,
          columns: columns,
          targetColumn: targetColumn,
        );
        expect(window.newer % columns, targetColumn);
        expect((window.newer + 1 + window.older) % columns, 0);
        expect(window.newer, inInclusiveRange(1, 50));
        expect(window.older, inInclusiveRange(1, 50));
      }
    }
  });

  test('目标列下标超出列数时按列数取余', () {
    final wrapped = historyLocatorInitialWindow(
      baseCount: 50,
      columns: 2,
      targetColumn: 3,
    );
    final direct = historyLocatorInitialWindow(
      baseCount: 50,
      columns: 2,
      targetColumn: 1,
    );

    expect(wrapped.newer, direct.newer);
    expect(wrapped.older, direct.older);
  });
}
