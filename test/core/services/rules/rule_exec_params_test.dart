import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/models/rule/rule_exec_params.dart';
import 'package:flutter_test/flutter_test.dart';

///构造仅含文本内容的最小执行参数。
RuleExecParams _createParams() {
  return RuleExecParams(
    type: HistoryContentType.text,
    content: 'content',
  );
}

void main() {
  group('RuleExecParams 白名单判定', () {
    test('没有白名单结果时不丢弃', () {
      final params = _createParams();
      expect(params.toApplyResult().isDropped, isFalse);
    });

    test('全部白名单未通过时丢弃', () {
      final params = _createParams();
      params.recordWhitelistResult(dropped: true);
      params.recordWhitelistResult(dropped: true);
      expect(params.toApplyResult().isDropped, isTrue);
    });

    test('执行失败的白名单按未通过计入后丢弃', () {
      final params = _createParams();
      //执行器对执行失败的白名单规则统一按未通过记录，避免坏规则导致整体放行
      params.recordWhitelistResult(dropped: true);
      expect(params.toApplyResult().isDropped, isTrue);
    });

    test('任一白名单通过时放行', () {
      final params = _createParams();
      params.recordWhitelistResult(dropped: true);
      params.recordWhitelistResult(dropped: false);
      expect(params.toApplyResult().isDropped, isFalse);
    });

    test('普通规则命中丢弃时与白名单结果无关', () {
      final params = _createParams();
      params.recordWhitelistResult(dropped: false);
      params.isDrop = true;
      expect(params.toApplyResult().isDropped, isTrue);
    });
  });
}
