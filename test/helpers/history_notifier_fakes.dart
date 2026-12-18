import 'dart:ui' show Size;

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_tables.dart';
import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/device_registry.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/script/models/scripts_state.dart';
import 'package:clipshare/core/services/script/script_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/features/history/providers/history_provider.dart';
import 'package:clipshare/features/home/providers/drawer_provider.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/app/version.dart';
import 'package:clipshare/shared/models/script/script_exec_result.dart';
import 'package:clipshare/shared/models/script/script_item.dart';
import 'package:clipshare/shared/utils/sorted_list.dart';
import 'package:clipshare/shared/widgets/base/multi_drawer.dart';
import 'package:flutter_test/flutter_test.dart';

/// 设备状态固定为单台本机设备，避免卡片头部触库。
class FakeDeviceNotifier extends DeviceNotifier {
  @override
  Future<DeviceState> build() async {
    return DeviceState(
      storedDevices: const {},
      discoveryDevices: const {},
      registry: DeviceRegistry(),
      self: const Device(
        guid: 'self',
        devName: 'Self',
        uid: 0,
        type: 'Windows',
        isPaired: true,
      ),
      selfId: 'self',
    );
  }
}

/// 标签状态固定为给定映射，缺省为空。
class FakeTagNotifier extends TagNotifier {
  FakeTagNotifier({this.tagsByHisId = const <int, Set<String>>{}});

  final Map<int, Set<String>> tagsByHisId;

  @override
  Future<TagState> build() async {
    return TagState(tagsByHisId: tagsByHisId, tagNameCount: const {});
  }
}

/// 来源状态固定为空，避免读取来源库。
class FakeClipboardSourceNotifier extends ClipboardSourceNotifier {
  @override
  Future<ClipboardSourceState> build() async {
    return const ClipboardSourceState(
      appInfos: <String, AppInfo>{},
      installedApps: <String, AppInfo>{},
    );
  }
}

/// 实时列表固定为给定记录，不启动数据库监听，并记录收到的增量事件。
class FakeHistoriesNotifier extends HistoriesNotifier {
  FakeHistoriesNotifier(this.items);

  final List<History> items;
  final deltas = <HistoryDeltaEvent>[];

  @override
  HistoryList build() {
    return SortedList<History>(
      comparator: historyComparator,
      capacity: historyPageSize,
      deduplicate: true,
      keyOf: historyKeyOf,
    )..addAll(items);
  }

  @override
  void addDelta(HistoryDeltaEvent delta) {
    deltas.add(delta);
    super.addDelta(delta);
  }
}

/// 同步推送固定为空实现，仅记录推送的操作记录。
class FakeSyncPushNotifier extends SyncPushNotifier {
  final pushed = <OperationRecord>[];

  @override
  void build() {}

  @override
  Future<void> pushRecord(OperationRecord record) async {
    pushed.add(record);
  }
}

/// 抽屉状态固定绑定到给定控制器，供抽屉用例在 MultiDrawer 宿主内渲染。
class FakeDrawerNotifier extends DrawerNotifier {
  FakeDrawerNotifier(this.controller);

  final MultiDrawerController controller;

  @override
  DrawerState build() {
    return DrawerState(controller: controller);
  }
}

/// 构造仅用于生成雪花 id 的本机信息，避免触达平台设备查询。
LocalDeviceInfo fakeLocalDeviceInfo() {
  return LocalDeviceInfo(
    baseDeviceInfo: BaseDeviceInfo(
      guid: 'guid',
      name: 'dev',
      type: PlatformType.windows,
    ),
    appVersion: const AppVersion('1.5.5', '32'),
    androidOsVersion: 0,
    localName: 'dev',
    self: const Device(
      guid: 'guid',
      devName: 'dev',
      uid: 0,
      type: 'windows',
      isPaired: true,
    ),
  );
}

/// 构造一条可直接展示的历史记录。
History testHistory({
  int id = 1,
  String content = 'hello world',
  HistoryContentType type = .text,
  String? source,
  bool top = false,
  bool sync = true,
  int size = 5,
}) {
  return History(
    id: id,
    uid: 0,
    time: '2026-12-06 12:00:00',
    content: content,
    type: type.value,
    devId: 'dev',
    source: source,
    top: top,
    sync: sync,
    size: size,
  );
}

/// 固定测试视口尺寸，用例结束后恢复默认。
void setViewSize(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}


/// 脚本服务固定为空列表，避免卡片与详情菜单测试启动 Lua 与数据库依赖。
class FakeScriptsNotifier extends ScriptsNotifier {
  @override
  Future<ScriptsState> build() async {
    return const ScriptsState(scripts: []);
  }

  @override
  Future<ScriptExecResult> executeScript(
    ScriptItem script,
    Map<String, dynamic> params, {
    required HistoryContentType type,
  }) async {
    return ScriptExecResult.error('unsupported');
  }
}
