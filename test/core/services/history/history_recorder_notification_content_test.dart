import 'dart:convert';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/rules/models/rule_state.dart';
import 'package:clipshare/core/services/rules/rules_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/core/settings/notification/notification_settings.dart';
import 'package:clipshare/core/settings/notification/notification_settings_provider.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/models/rule/rule_apply_result.dart';
import 'package:clipshare/shared/models/rule/rule_exec_result.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:clipshare_clipboard_listener/models/clipboard_source.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 隔离标签写入，仅允许流程继续。
class _FakeTagNotifier extends TagNotifier {
  @override
  Future<TagState> build() async => const TagState(tagsByHisId: {}, tagNameCount: {});

  @override
  Future<bool> add(HistoryTag tag, {bool notifyPeers = true}) async => true;
}

/// 隔离来源库查询，返回空来源状态。
class _FakeClipboardSourceNotifier extends ClipboardSourceNotifier {
  @override
  Future<ClipboardSourceState> build() async => const ClipboardSourceState(appInfos: {}, installedApps: {});
}

/// 固定返回规则改写结果，验证通知内容字段的保留。
class _FakeRulesExecutorNotifier extends RulesExecutorNotifier {
  @override
  Future<RuleState> build() async => const RuleState(rules: [], scriptModules: []);

  @override
  Future<RuleExecResult> apply(HistoryContentType type, String content, ClipboardSource? source) async {
    return RuleExecResult.success(
      const RuleApplyResult(
        title: '规则标题',
        content: '规则内容',
        tags: <String>{},
        isSyncDisabled: false,
        isFinalRule: false,
      ),
    );
  }
}

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late HistoryRecorderNotifier recorder;

  setUp(() async {
    l10n = AppLocalizationsEn();
    db = AppDatabase(DatabaseConnection(NativeDatabase.memory()));
    container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
        idProvider.overrideWith((ref) => Snowflake(1)),
        clipboardSettingsProvider.overrideWith((ref) => const ClipboardSettings()),
        notificationSettingsProvider.overrideWith((ref) => const NotificationSettings(enableRecordNotification: true)),
        clipboardSourceProvider.overrideWith(_FakeClipboardSourceNotifier.new),
        tagProvider.overrideWith(_FakeTagNotifier.new),
        rulesExecutorProvider.overrideWith(_FakeRulesExecutorNotifier.new),
      ],
    );
    await container.read(appDbProvider.future);
    await container.read(notificationSettingsProvider.future);
    await container.read(clipboardSourceProvider.future);
    await container.read(tagProvider.future);
    await container.read(rulesExecutorProvider.future);
    await container.read(historyRecorderProvider.future);
    recorder = container.read(historyRecorderProvider.notifier);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('通知规则改写保留原始图片与包名字段', () async {
    const imgBase64 = 'aW1hZ2U=';
    final history = History(
      id: 100,
      uid: 0,
      time: '2026-12-21 08:00:00',
      content: jsonEncode({
        'pkg': 'com.example.chat',
        'title': '原标题',
        'content': '原内容',
        'img': imgBase64,
      }),
      type: HistoryContentType.notification.value,
      devId: 'dev-1',
      top: false,
      sync: false,
      size: 0,
    );
    final eventFuture = recorder.events.first;
    recorder.emitRaw(RawHistoryEvent(history: history, sync: false));
    final event = await eventFuture.timeout(const Duration(seconds: 5));
    final content = jsonDecode(event.history.content) as Map<String, dynamic>;
    expect(content['title'], '规则标题');
    expect(content['content'], '规则内容');
    expect(content['pkg'], 'com.example.chat');
    expect(content['img'], imgBase64);
    final saved = await db.historyDao.getLatestHistory();
    expect(saved?.content, event.history.content);
  });
}
