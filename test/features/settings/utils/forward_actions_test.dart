import 'package:clipshare/features/settings/utils/forward_actions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('根路径按段边界归一化，子目录不算根路径', () {
    expect(isRootStorageBaseDir('/'), isTrue);
    expect(isRootStorageBaseDir(' // '), isTrue);
    expect(isRootStorageBaseDir('/clipshare'), isFalse);
    expect(isRootStorageBaseDir('clipshare/'), isFalse);
  });
}
