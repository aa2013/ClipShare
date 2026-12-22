import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/device_registry.dart';
import 'package:clipshare/core/services/device/events/device_lifecycle_event.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/history/missing_data_sync_progress_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_provider.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/app/version.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 固定空设备状态源，跳过数据库加载并提供生命周期事件流。
class _FakeDeviceNotifier extends DeviceNotifier {
  @override
  Future<DeviceState> build() async {
    return DeviceState(
      storedDevices: const {},
      discoveryDevices: const {},
      registry: DeviceRegistry(),
      self: emptyDevice(guid: 'self', devName: 'Self', type: 'Windows', isPaired: true),
      selfId: 'self',
    );
  }
}

/// 构造只挂载设备状态与补数进度服务的容器。
ProviderContainer _createContainer() {
  return ProviderContainer(
    overrides: [
      deviceProvider.overrideWith(_FakeDeviceNotifier.new),
      localDeviceInfoProvider.overrideWith(
        (ref) async => LocalDeviceInfo(
          baseDeviceInfo: BaseDeviceInfo(guid: 'self', name: 'self', type: PlatformType('Windows')),
          appVersion: const AppVersion('1.0.0', '100'),
          androidOsVersion: 0,
          localName: 'self',
          self: emptyDevice(guid: 'self', devName: 'Self', type: 'Windows', isPaired: true),
        ),
      ),
    ],
  );
}

/// 预热设备状态与本地信息并订阅补数进度服务。
void _mount(ProviderContainer container, FakeAsync async) {
  container.read(deviceProvider.future).ignore();
  container.read(localDeviceInfoProvider.future).ignore();
  async.flushMicrotasks();
  container.read(missingDataSyncProgressProvider);
  async.flushMicrotasks();
}

/// 推进节流快照与状态事件。
void _advance(FakeAsync async, [Duration duration = const Duration(milliseconds: 250)]) {
  async.elapse(duration);
  async.flushMicrotasks();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('全部完成后保留完成态快照，保持超时后清空', () {
    fakeAsync((async) {
      final container = _createContainer();
      _mount(container, async);
      final sync = container.read(messageSyncProvider.notifier);
      sync.emitMissingDataBatch('dev-1', 1, 3);
      sync.emitMissingDataBatch('dev-2', 1, 2);
      _advance(async);

      var state = container.read(missingDataSyncProgressProvider);
      expect(state.syncing, isTrue);
      expect(state.completed, isFalse);
      expect(state.sumSeq, 2);
      expect(state.sumTotal, 5);

      sync.emitMissingDataBatch('dev-1', 3, 3);
      sync.emitMissingDataBatch('dev-2', 2, 2);
      _advance(async);

      state = container.read(missingDataSyncProgressProvider);
      expect(state.syncing, isFalse);
      expect(state.completed, isTrue);
      expect(state.entries, isNotEmpty);
      expect(state.sumSeq, 5);
      expect(state.sumTotal, 5);

      // 完成态保持 2s 后清空整表
      _advance(async, const Duration(seconds: 2));
      state = container.read(missingDataSyncProgressProvider);
      expect(state.completed, isFalse);
      expect(state.entries, isEmpty);
      container.dispose();
    });
  });

  test('完成态保持期内收到新补数按新一轮重新开始', () {
    fakeAsync((async) {
      final container = _createContainer();
      _mount(container, async);
      final sync = container.read(messageSyncProvider.notifier);
      sync.emitMissingDataBatch('dev-1', 2, 2);
      _advance(async);
      expect(container.read(missingDataSyncProgressProvider).completed, isTrue);

      sync.emitMissingDataBatch('dev-1', 1, 3);
      _advance(async);

      final state = container.read(missingDataSyncProgressProvider);
      expect(state.syncing, isTrue);
      expect(state.completed, isFalse);
      expect(state.sumSeq, 1);
      expect(state.sumTotal, 3);
      container.dispose();
    });
  });

  test('设备断连移除对应进度', () {
    fakeAsync((async) {
      final container = _createContainer();
      _mount(container, async);
      final sync = container.read(messageSyncProvider.notifier);
      sync.emitMissingDataBatch('dev-1', 1, 2);
      sync.emitMissingDataBatch('dev-2', 1, 4);
      _advance(async);

      container.read(deviceProvider.notifier).emitLifecycleEvent(const DeviceDisconnected('dev-1'));
      _advance(async);

      final state = container.read(missingDataSyncProgressProvider);
      expect(state.syncing, isTrue);
      expect(state.sumSeq, 1);
      expect(state.sumTotal, 4);
      container.dispose();
    });
  });
}
