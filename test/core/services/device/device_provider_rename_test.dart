import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/shared/models/history/module.dart';
import 'package:clipshare/shared/models/history/op_method.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/history_notifier_fakes.dart';

void main() {
  test('设备重命名写入数据库并生成推送的 update 操作记录', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final syncPush = FakeSyncPushNotifier();
    final container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
        localDeviceInfoProvider.overrideWith((ref) async => fakeLocalDeviceInfo()),
        idProvider.overrideWith((ref) => Snowflake(1)),
        syncPushProvider.overrideWith(() => syncPush),
      ],
    );
    addTearDown(container.dispose);
    await container.read(appDbProvider.future);
    await container.read(localDeviceInfoProvider.future);

    final device = emptyDevice(guid: 'dev-1', devName: 'Old', isPaired: true);
    await db.deviceDao.add(device);
    await container.read(deviceProvider.future);
    final notifier = container.read(deviceProvider.notifier);

    final success = await notifier.renameDevice(device, 'NewName');

    expect(success, isTrue);
    expect((await db.deviceDao.getById('dev-1'))?.customName, 'NewName');
    final records = await db.operationRecordDao.getByData('dev-1');
    expect(records, hasLength(1));
    expect(records.single.module, Module.device);
    expect(records.single.method, OpMethod.update);
    expect(syncPush.pushed.map((record) => record.id), [records.single.id]);
  });
}
