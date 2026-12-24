import 'package:clipshare/features/history/widgets/card/history_card_content.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('弹窗图片预览仅查看单张，文件记录始终按单张处理', () {
    expect(
      historyImagePreviewParams(popup: false, isFile: false),
      (onlyView: false, single: false),
    );
    expect(
      historyImagePreviewParams(popup: true, isFile: false),
      (onlyView: true, single: true),
    );
    expect(
      historyImagePreviewParams(popup: false, isFile: true),
      (onlyView: false, single: true),
    );
  });
}
