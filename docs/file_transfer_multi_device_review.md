# 文件多设备发送审查记录

> 审查日期：2026-12-02
> 审查范围：`FileTransferNotifier` 发送调度、三条发送通道（直连 / 中转 / 存储中转）、接收端收尾
> 结论：主链路（按设备串行、跨设备并行、任务与文件 id 独立、目录结构展开）正常；存在 1 个必修缺陷与 3 项待办

## 一、正常的部分

1. **调度并发模型正确。**
   `home_page.dart` 对每个选中设备调用 `sendFiles`；`FileTransferNotifier._pumpingDevices`（`file_transfer_provider.dart`）保证同一设备严格串行，不同设备并行推进。

2. **任务粒度独立。**
   每个「设备 × 文件」组合生成独立任务与独立 `fileId`（雪花 id），`groupKey` 由协议文件名首段目录得出，文件夹在 `expandPendingFiles` 阶段展开为带 `relativeDirs` 的文件明细。

3. **三条通道的选择正确。**
   `_sendByProtocol` 按设备注册表协议分发：`direct` → 临时端口反连，`server` → 中转服务器，`webdav` / `s3` → 存储中转。协议未知时跳过并告警，不会静默失败。

4. **接收端收尾统一。**
   三条通道最终都汇入 `FileReceiverNotifier._completeReceive`，统一写历史、发通知、刷新媒体库。

5. **记录删除与多设备语义自洽。**
   文件记录两端共用同一个 `fileId`，但文件类型的 add / delete 均不参与同步，一端删除记录不影响其他接收端与发送端。

## 二、必修缺陷

### P0：存储中转多设备时后接收方下载失败

**位置**：`lib/core/services/transport/file/sender/storage_send_channel.dart`、`lib/core/services/transport/file/receiver/file_receiver_provider.dart`

**现象**：一次向 N（N ≥ 2）台存储中转设备发送同一文件，先完成下载的设备会删除云端文件，后续设备下载失败。

**成因**：
- 云端文件路径为 `history/{selfDevId}/{yyyy-MM-dd}/files/{fileName}`，按发送端与日期归档，**不区分目标设备**。
- 发送端只上传一次，然后向每个目标设备分别发送 `WsMsgType.syncFile` 通知。
- 每个接收端在 `receiveFromStorage` 成功下载后执行：

  ```dart
  await _removeStorageFile(client, infoPath);
  await _removeStorageFile(client, storageFilePath);
  ```

  先完成的接收端删掉云端对象，后到的接收端 `downloadFile` 返回 `false`，抛出 `download storage file failed`，任务被置为 error。

**备注**：该缺陷在重构前基线（dev 分支 `storage_service.dart` 的 `_processSyncFileMsg`）中同样存在，属存量问题，非本次重构引入。

**修复方向**（择一）：
1. 发送端在 `syncFile` 通知中携带目标设备总数与序号，接收端仅在序号为最后一个时清理云端文件。
2. 接收端不删云端文件，改由发送端在通知发出后延迟清理（需确认对端已下载，否则丢文件）。
3. 云端路径按目标设备分目录归档（`.../files/{targetDevId}/{fileName}`），各设备独立删除，代价是同一文件重复上传或需要服务端复制。

## 三、待办项

### P1：`_sendRoutedFile` 绕过发送调度

**位置**：`lib/core/services/transport/storage/storage_provider.dart` 的 `_sendRoutedFile`

**问题**：该方法直接构造 `FileSendJob`（`CancelToken.none`、`onProgress: (_) {}`），不经过 `FileTransferNotifier`，因此：
- 不写发送历史（`_recordSendHistory` 只在调度器内调用）；
- UI 无进度、不可取消。

**当前影响**：主发送流程走 `_sendByProtocol → storage.sendFile(job)`，不经过此方法，属潜在问题。一旦多窗口、消息路由等入口通过 `MsgType.file` 消息触发发送，就会出现「文件发出去了但历史里没有、进度条不动」。

**修复方向**：改为调用 `FileTransferNotifier.sendFiles`，统一进度、取消与历史写入。

### P2：中转通道 waiter 注册晚于控制消息发送

**位置**：`forward_send_channel.dart` 的 `send`

**问题**：`_readyWaiters` 在 `client.add(msg.encodePacket())` **之后**才注册。若中转服务器回 `fileReceiverConnected` 极快，存在回调早于注册的窗口，导致等待 5 秒超时后误判失败。

**当前影响**：理论上存在，实际中转需接收端主动连接，窗口极小，未见复现。

**修复方向**：把 `_waitReceiverReady` 的 waiter 注册提前到发送控制消息之前。

### P2：直连通道每文件每设备开临时端口，无重试

**位置**：`direct_socket_send_channel.dart`

**问题**：每个任务 `ServerSocket.bind(anyIPv4, 0)` 申请临时端口，等待对端反连 5 秒超时。多设备 × 多文件时端口与等待并存；防火墙环境下每次都要新端口放行/探测，失败率高且无重试机制。

**当前影响**：功能可用，但弱网/严格防火墙场景成功率低，失败只置任务 error，需用户手动重发。

**修复方向**：单次会话复用同一临时端口；或失败后有限次自动重试；或在设备能力协商阶段预先探测可用端口。

## 四、附：本次一并确认的行为

文件记录的删除已改为纯本地语义（见 `HistoryDeleteNotifier`）：

- 文件类型记录**不写操作记录、不推送同步**，两端记录相互独立；
- 发送端的记录不提供「连带删除文件」（`content` 是用户源文件），仅接收端可删本地副本；
- 该规则由顶级函数 `canDeleteHistoryLocalFile` 统一判定，主历史页与文件传输页共用。
