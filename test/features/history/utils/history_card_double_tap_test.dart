import 'package:clipshare/features/history/utils/history_card_double_tap.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('移动端主窗口启用双击打开文件或复制', () {
    expect(
      resolveHistoryCardDoubleTapMode(
        popup: false,
        desktopPlatform: false,
        selectMode: false,
        clickToPaste: false,
      ),
      HistoryCardDoubleTapMode.copyOrOpenFile,
    );
  });

  test('桌面端主窗口不启用双击', () {
    expect(
      resolveHistoryCardDoubleTapMode(
        popup: false,
        desktopPlatform: true,
        selectMode: false,
        clickToPaste: false,
      ),
      HistoryCardDoubleTapMode.none,
    );
  });

  test('弹窗未开启单击粘贴时双击复制粘贴，开启后不挂双击', () {
    expect(
      resolveHistoryCardDoubleTapMode(
        popup: true,
        desktopPlatform: true,
        selectMode: false,
        clickToPaste: false,
      ),
      HistoryCardDoubleTapMode.copyAndPaste,
    );
    expect(
      resolveHistoryCardDoubleTapMode(
        popup: true,
        desktopPlatform: false,
        selectMode: false,
        clickToPaste: true,
      ),
      HistoryCardDoubleTapMode.none,
    );
  });

  test('多选模式禁用全部双击', () {
    expect(
      resolveHistoryCardDoubleTapMode(
        popup: false,
        desktopPlatform: false,
        selectMode: true,
        clickToPaste: false,
      ),
      HistoryCardDoubleTapMode.none,
    );
    expect(
      resolveHistoryCardDoubleTapMode(
        popup: true,
        desktopPlatform: false,
        selectMode: true,
        clickToPaste: false,
      ),
      HistoryCardDoubleTapMode.none,
    );
  });
}
