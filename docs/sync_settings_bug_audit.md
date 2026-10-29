# 同步设置项缺陷核查报告

> 核查日期：2026-12-02
> 分支：`refactor-feature-based-structure`，基线 HEAD `0e4cac01`（修复 通过ClipShare打开文件时 go_router 报 no routes for location 的问题）
> 方式：静态审查（逐条追调用链）+ SQLite 复现补数时间过滤 SQL；未运行 App
> 范围：测试反馈的 6 条「同步设置 / 路径设置」预期失败项
> 结论口径：**真实** = 静态可确证；**部分真实** = 部分场景成立；**存疑** = 代码链路存在但静态无法证伪，需真机日志定性

## 一、结论总表

| # | 测试项 | 结论 | 一句话根因 |
|---|---|---|---|
| 1 | 同步设置-自动同步缺失数据（亮屏/连接后均发起请求） | **部分真实**（已修复亮屏入口） | 连接成功、配对完成会触发补数；**亮屏没有补数入口**，只有"亮屏发现设备"，设备恰好需要重连时才间接补数 |
| 2 | 同步设置-屏幕解锁后自动复制 | **已修复（待真机复测）** | 原两处行为偏差已对齐 dev：锁屏期间照常复制并记待重放、解锁重放去掉 latest 单调门；主要剩余风险为解锁广播未送达，另有两条与 dev 同源的已知风险 |
| 3 | 同步设置-保存图片到相册 | **真实（失败点明确）** | 落盘到 `Pictures/ClipShare` 的写入异常被上层 catch 吞掉，整条图片历史不入库、不回 ACK；权限被拒/被回收即触发 |
| 4 | 同步设置-同步数据范围限制 | **部分真实** | socket 直连补数路径按配置过滤正确；**存储中转补拉完全不读该配置**（存量行为，dev 同款）；且该限制由"补数响应方"的配置决定，与测试端直觉不一致 |
| 5 | 路径设置-图片保存路径（Android） | **部分真实** | 仅作用于"接收的同步图片"；本机截图/本地复制的图片写死应用私有目录，不读该配置（dev 同款） |
| 6 | 路径设置-修改后立即展示且生效 | **真实** | 改完只 refresh 了 `syncSettingsProvider`，而 `SyncSettings` 里没有路径字段；`appPathsProvider` 运行期从不失效，UI 与业务都继续用启动时缓存的旧路径，重启才生效 |

## 二、逐项详述

### 1. 自动同步缺失数据（亮屏/连接后）

**预期**：启用时，屏幕亮起或连接成功后都发起数据请求补同步；关闭时什么都不做。

**现状**

| 触发时机 | 是否触发补数 | 位置 |
|---|---|---|
| Socket 握手完成且已配对 | 是 | `session_provider.dart:396` `unawaited(requestMissingData())` |
| 配对流程成功 | 是（受 `autoSyncMissingData` 门控） | `session_message_handler.dart:170`、`:190` |
| 设备详情页手动"同步数据" | 是（不受开关影响） | `device_page.dart:578` |
| 存储中转 WS 重连 | 是（受开关门控） | `storage_provider.dart` `_onWsConnected` → `_loadMissingData` |
| 屏幕亮起 | 是（受开关门控） | `screen_missing_data_provider.dart` 亮屏 → `requestMissingData()` |

`ScreenOpenedEvent` 的消费者：
- `screen_missing_data_provider.dart`：亮屏 → `requestMissingData()`（无参形式自带 `autoSyncMissingData` 门控）
- `discovery_provider.dart:87-92`：亮屏 → `startDiscoveryDevices(scan: enableAutoSyncOnScreenOpened)`
- `transport_heartbeat_provider.dart:145-161`：亮屏 → 重启心跳任务
- `app_lock_provider.dart:162`：亮屏 → 解锁校验

dev 基线是在 `home_controller.onScreenOpened()` 里直接 `sktService.reqMissingData()`（受 `autoSyncMissingData` 门控），重构后迁移为独立的 `ScreenMissingDataNotifier`，在 `app_startup_provider.dart` 的传输服务挂载段预加载。

**补数去重**：设备在线时亮屏会额外发一次 `reqMissingData`；断连设备由重连路径补数。补数响应方按缺失游标推送，重复请求只会多一轮空响应，不会重复落库。

**测试**：`test/core/services/transport/socket/screen_missing_data_provider_test.dart` 覆盖亮屏触发、息屏/解锁不触发、请求异常不外溢三种情况。

**另注**：`enableAutoSyncOnScreenOpened` 的文案是"屏幕亮起时发现设备"，属于发现设置，与此项是两个开关，不能用它解释预期。

**修复记录**：新增 `ScreenMissingDataNotifier`（`lib/core/services/transport/socket/session/screen_missing_data_provider.dart`），订阅屏幕事件，亮屏调用 `SessionNotifier.requestMissingData()`；在 `app_startup_provider.dart` 传输服务挂载段预加载。异常只记日志，避免后台未捕获异常。

### 2. 屏幕解锁后自动复制

**预期**：屏幕解锁后，自动复制屏幕熄灭期间同步过来的最新一条数据。

**现状链路**（`sync_auto_copy_provider.dart`）

- `:48-53` 只接受 `isAdd && fromSync` 的历史 delta
- `:56-77` 过 latest 单调门、类型与图片开关后，**锁屏态下照常 `copyContent()` 并记入 `_pendingCopy`**
- `:88-97` `ScreenClosedEvent` → 锁屏；`ScreenUnlockedEvent` → 解锁并重放，两条均有 debug 日志
- `:102-109` 重放只受 `reCopyOnScreenUnlocked` 开关控制

**与 dev 的行为对照**

dev（`history_controller.dart:724-738`、`:944-956`）锁屏期间照常调用 `copyContent()`（`:733`），同时记录待重放；解锁后仅按开关重放，无其他条件。重构版现已对齐该语义。

两处机制差异（正常流程下等价，不影响判定）：

- dev 的复制还受 `if (!loadingMissingData || _missingDataCopyMsg == history.id)`（`:724`）门控，即补数只复制批次最新一条；重构版用 latest 单调门近似实现同一目标。
- dev 的待重放是"最后一条覆盖"（`:736-737`），重构版是"保留 id 最大者"；同步消息按 id 递增到达，两者实际等价。

**关于"复制是否成功"的取舍**：dev 的 `copy = true` 并非复制成功，只表示类型可复制；`copyContent()` 返回 `void`，且 Android 原生 `copy` 对文本无条件 `result.success(true)`（`ClipshareClipboardListenerPlugin.kt:471-503`），锁屏被系统丢弃时同样返回成功。因此无法据返回值判定，锁屏态下一律记待重放，与 dev 一致。

**已知风险**

| 风险 | 影响 | 来源 |
|---|---|---|
| 解锁广播未送达（引擎被回收、ROM 未投递 `ACTION_USER_PRESENT`） | 解锁重放不执行；但锁屏期间已复制过，剪贴板内容仍在（除非系统丢弃了写入） | 平台限制 |
| 原生 `ignoreNextCopy` 单标志未消费 | 锁屏写入被系统丢弃时该标志不会被消费，下一条真实外部复制会被吞掉一次，表现为少记一条本机历史 | 与 dev 同源，非本次引入 |
| 重放无 latest 门 | 锁屏期间若本机产生更新内容，重放会把剪贴板覆盖回锁屏期间那条旧内容 | 与 dev 同源，为对齐语义有意保留 |
| 无安全锁机型只发 `ACTION_SCREEN_ON`/`ACTION_SCREEN_OFF`，不发 `ACTION_USER_PRESENT` | `_screenLocked` 永不回落，"解锁后重新复制"对该类机型失效（复制本身正常） | 与 dev 同源，非本次引入 |

**为何仍标"待真机复测"**：静态链路已与 dev 等价，无法证明必成功。若真机仍失败，需确认解锁广播是否到达 Dart 侧——`ScreenClosedEvent` / `ScreenUnlockedEvent` 现已有 debug 日志可直接观察。

**测试**：`test/core/services/history/sync_auto_copy_provider_test.dart` 覆盖亮屏复制、锁屏复制+暂存、开关门控、多条只留最新、重放不受 latest 前进影响、旧记录不复制、非 add/非同步来源不复制、连续锁屏解锁幂等、无待重放时解锁不复制共 9 种情况。

**修复记录**：`sync_auto_copy_provider.dart` 改为锁屏期间照常 `copyContent()` 并一律记入 `_pendingCopy`（仅保留 id 最大者），解锁重放删除 latest 单调门只留设置开关，补 `ScreenClosedEvent` / `ScreenUnlockedEvent` 的 debug 日志；`_onSyncedHistory` 由"锁屏即返回"改为"先复制后暂存"。

### 3. 保存图片到相册（仅 Android / iOS）

**预期**：关闭时保存到应用私有目录且可选路径；开启时 Android 保存到 `Pictures/ClipShare`。

**现状**：`history_sync_provider.dart:340-367`（`_saveImage`）

```dart
dir = saveToPictures ? '$androidPicturesPath/$appName' : _appPaths.imageStorePath;
// 权限不满足时请求，但请求后不复查
if (!await PermissionHelper.testAndroidStoragePerm(rootStorePath, osVersion, dir)) {
  await PermissionHelper.reqAndroidStoragePerm(rootStorePath, osVersion, dir);
}
...
await file.parent.create(recursive: true);
await file.writeAsBytes(data, flush: true);
if (isAndroid && saveToPictures) {
  _androidChannel.notifyMediaScan(file.path);
}
```

路径与媒体扫描逻辑和 dev 等价，**问题在失败处理**：

- `Pictures` 不在 `Download` 下，Android 11+ 需要 `MANAGE_EXTERNAL_STORAGE`。设置页开关时申请过，但权限可能被拒绝或被系统回收；`_saveImage` 里请求后不复查，写入直接抛异常。
- 异常向上冒泡到 `_listenSyncEvents` 的 `try/catch`（`history_sync_provider.dart:145-163`），只记日志：**整条图片历史不落库、不投递事件、不发 ACK**。发送端因此每次补数都会重发这张图，表现为"图片同步不到 / 相册里没有"。
- iOS 分支（`:352-357`）：保存相册成功/失败后仍会写 `fileStorePath` 并把 `content` 指过去，与 Android 行为不一致（不影响本条判定）。

**修复建议**
- 写入前复查权限，失败时回退到 `imageStorePath` 并记录明确日志，而不是让整条记录失败。
- 写盘失败时给用户可见提示（或至少区分"权限"与"磁盘"两类原因落日志）。
- 不改变"发送端重试到 ACK"的协议语义，但要让失败可观测。

**补充**：手动入口（`preview_page.dart`，文案已由"保存至相册"改为"保存到本机"）与本项不是同一条路径：源图片在应用私有目录时才显示，目标按图片存储路径决策，仅当该路径仍为私有目录时回退 `Pictures/ClipShare`。

### 4. 同步数据范围限制

**预期**：开启后，请求同步数据时只同步指定时间范围内的数据。

**现状**

| 路径 | 是否应用 `syncOutdateLimitTime` | 位置 |
|---|---|---|
| socket 直连 / 在线补数（`reqMissingData` → `sendMissingData`） | 是 | `sync_push_provider.dart:244-248` → `operation_record_dao.dart:24-53` |
| 存储中转补拉（WebDAV / S3） | **否** | `storage_provider.dart:650-683` 仅按"已同步游标 + 日期目录"过滤 |
| 实时单条同步（`sync`） | 不适用 | 按设计只补"缺失"数据 |

SQL 已用 SQLite 复现验证：

```
limit=0     -> 5 分钟前、2 天前的记录都返回
limit=3600  -> 只返回 5 分钟前的记录
limit=86400 -> 只返回 5 分钟前的记录（2 天前被过滤）
```

`record.time` 为 `DateTime.toString()`（`yyyy-MM-dd HH:mm:ss.SSSSSS`），`strftime('%s', ...)` 能正确解析小数秒，无格式问题。

**两个容易误判为"失败"的点**

1. 该限制由**补数响应方（发送数据的一方）**读取本地配置决定，请求方的设置不随消息传递。只在一端开启时，必须开启在"有数据的那一端"才看得到效果。
2. 存储中转模式下该配置完全不生效（dev 同样不生效，属存量差异，非重构回归）。

**修复建议**（若需覆盖存储中转）：在 `_collectMissingHistorySyncMapForDevice` 里按 `syncOutdateLimitTime` 过滤日期目录与记录时间，或直接复用 `getSyncRecord` 的过滤条件。

### 5. 图片保存路径（仅 Android）

**预期**：启用后，图片保存到该自定义位置。

**现状**：该配置只有一个消费点——`_saveImage` 里"接收同步图片"的分支（`history_sync_provider.dart:346`）。

本机产生的图片走另一条路：`history_recorder_provider.dart:182`

```dart
var newPath = '${isAndroid ? appPaths.androidPrivatePicturesPath : appPaths.screenShotStorePath}/${tempFile.fileName}';
```

**写死应用私有 Pictures 目录，不读 `imageStorePath`**（dev 同款，`:482`）。因此：
- 接收同步图片 → 落在自定义路径 ✅
- 本机截图 / 本机复制图片 → 永远落私有目录 ❌

设置项描述为"图片存储路径"，用户自然预期覆盖所有图片。若测试方法是"手机本地截图后检查自定义路径"，失败成立。

**修复建议**：`_preProcess` 的图片分支按 `saveToPictures`/`imageStorePath`/`androidPrivatePicturesPath` 统一决策，并对自定义路径做可写性校验（不可写时回退私有目录）。

### 6. 路径修改后立即展示且生效（确证缺陷）

**预期**：修改保存路径后，电脑与手机的设置页立即展示新值，并且立即可用于后续保存。

**现状**

- 设置页写库后只做 `final _ = await ref.refresh(syncSettingsProvider.future);`
  - 图片路径：`settings_sync_page.dart:203-204`
  - 文件路径：`settings_sync_page.dart:243-244`
- 但 `SyncSettings`（`core/settings/sync/sync_settings.dart`）**只有 6 个字段，没有任何路径字段**，因此这次 refresh 与路径完全无关。
- 路径的真正来源是 `appPathsProvider`（`core/settings/app_paths/app_paths_provider.dart:36-54`，启动时读 DB）。全仓**没有任何 `ref.refresh` / `ref.invalidate` / `ref.listen` 作用于 `appPathsProvider`**（已全量搜索确认）。
- 结果：
  - 设置页 `ref.watch(appPathsProvider).requireValue` 拿到的仍是旧值 → **UI 不刷新**
  - `_saveImage`、`file_receiver_provider` 等 `ref.read(appPathsProvider...)` 拿到的也是旧值 → **业务不生效**
  - 只有重启（provider 重新构建）后才生效

**修复建议**
- 写入 DB 成功后追加 `final _ = await ref.refresh(appPathsProvider.future);`（按 AGENTS.md 4.7，async provider 一律 `await refresh(future)`，禁止 `invalidate`）。
- 若担心 `appPathsProvider` 重建代价（涉及 `getExternalStorageDirectories`、日志目录等），可拆分出只含"存储类路径"的轻量 provider；但不要在设置页做 `ref.read` 后手工拼路径，避免出现第二个路径来源。
- `settings_sync_page.dart` 里其它 `refresh(syncSettingsProvider.future)` 是有效的（那些字段确实在 `SyncSettings` 中），无需改动。

**修复记录**：新增 `features/settings/utils/store_path_config.dart` 的 `saveStorePath`，写库后 `await ref.refresh(appPathsProvider.future)`；图片路径卡与文件路径卡改为调用该函数，不再 refresh `syncSettingsProvider`。两个路径卡在已自定义路径时额外提供"恢复默认"入口（写入未配置值，`AppPaths.imageStorePathCustomized` / `fileStorePathCustomized` 控制显隐）。用例 `test/features/settings/utils/store_path_config_test.dart` 断言写库后 `appPathsProvider` 重建次数递增、新路径立即生效、恢复默认后回退平台默认并清除自定义标记。

## 三、附带发现（不在本次反馈内，供参考）

1. `docs/refactor_feature_based_review.md` 3.3 第 2 条已过时：报告称"`imageStorePath` 只写不读、重启即失效"，现状 `app_paths_provider.dart:46-54` 已从 DB 读取，重启后是生效的；真实剩余问题仅是"运行期不刷新"（即本报告第 6 项）。建议同步修订该文档，避免后续误判。
2. 图片落盘失败会不 ACK（第 3 项），对端会持续重发同一条图片记录，补数进度条可能长期不消失。修复第 3 项时一并覆盖。
3. `requestMissingData()` 无参形式自带 `autoSyncMissingData` 门控（`session_provider.dart:251`），带 `devId` 的手动调用不受开关影响，与设备页手动按钮的语义一致，属预期。

## 四、待真机验证清单

| 项 | 最小验证步骤 | 观察点 |
|---|---|---|
| 1 | 两端已配对并保持连接，一端复制文本 → 另一端息屏再亮屏 | 亮屏后另一端是否补到该条记录；关闭"自动同步缺失数据"后应不再补 |
| 2 | 锁屏 → 另一台设备复制文本 → 解锁 | 日志里 `screen closed` / `screen unlocked` 是否各出现一次；锁屏期间是否已复制（解锁前粘贴可验证）；解锁后剪贴板是否更新 |
| 3 | 关闭"存储至相册"后检查同步图片落点；再开启检查 `Pictures/ClipShare` 与相册 App | 落点是否正确；失败时日志里是否只有一条笼统异常 |
| 4 | 仅在有数据的一端把范围设为 1 小时，另一端请求补数 | 补数条数是否收敛到 1 小时内（socket 模式） |
| 5 | 自定义图片路径后，本机截图 | 截图落在私有目录还是自定义目录 |
| 6 | 修改图片/文件路径后不重启，直接查看设置页与接收文件 | 设置页展示值、实际落盘位置 |

## 五、建议修复顺序

1. **第 6 项**（机理确证、一行 refresh 即可修复、影响设置页全部路径）
2. **第 1 项**（补一个亮屏调用点，改动小）
3. **第 5 项**（统一图片落点决策，与第 3 项共用同一处代码）
4. **第 3 项**（权限复查 + 失败回退 + 可观测性）
5. **第 4 项**（存储中转补时间过滤，属增强）
6. **第 2 项**（已完成代码对齐 dev，待真机复测定性）
