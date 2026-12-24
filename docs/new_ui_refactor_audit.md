# dev → new-ui 重构对照汇总报告（修订版）

> **修复状态标记约定**：每修复完成一项，在对应条目标题编号后增加 `【已修复】`。
> 例如：`3.1 移动端大屏「通用」分区可见性不符合业务规则` 修复完成后改为 `3.1 【已修复】移动端大屏「通用」分区可见性不符合业务规则`。
> 中/低优先级条目同理，按 `编号 【已修复】 标题` 格式标记。

**对比对象**：旧实现 `dev`（`dc6026d5`） vs 重构分支 `new-ui`（`45f05096`）
**方式**：按 9 个功能域分块并行静态审查，关键结论已抽查源码复核；本次仅审查，未修改文件、未执行构建/测试。以下已按你的补充逐项修订；未补充项维持原结论。

**提交规范**：每修复一项就进行一次提交以便审查改动

---

## 0. 功能点清单（核对范围）

1. **启动与生命周期**：多窗口启动参数、路径初始化、DB 初始化/旧库迁移、配置预加载、主窗口尺寸/居中/最小化启动/标题栏、macOS 启动隐藏、Win+V 注入/接管/恢复、托盘、全局快捷键、单实例/二次启动、启动失败界面、系统主题同步、亮灭屏/网络切换事件、定时任务挂载
2. **剪贴板监听与记录**：监听方式（hiddenApi/通知/Shizuku/Root/无障碍）、来源记录、内容类型识别/去重/最大长度、黑名单/排除格式、截图监听与自动复制、剪贴板写入失败回退、分词服务、监听启停与权限联动
3. **规则 / 脚本 / Lua**：规则执行与优先级、触发时机、正则替换、脚本执行、白黑名单、阻止同步/改写内容、SMS 规则、Lua 沙箱/全局 API/模板/补全、规则导入导出、脚本模块/脚本管理与测试面板
4. **历史记录 UI 与操作**：列表/加载/排序/滚动、搜索与过滤、卡片菜单（复制/编辑/删除/标签/导出/拖拽）、详情抽屉/预览/大文本查看查找/分词/修改内容、标签、多选批量操作、图片保存、历史弹窗/悬浮窗位置尺寸与失焦关闭、定位与脚本入口
5. **配置系统与设置页**：`ConfigKey` 全量键、默认值、旧库存取兼容、读写副作用、设置页各分区逐项对照、自定义路径配置、配置备份兼容、设置搜索与平台可见性
6. **同步 / 备份 / 清理 / 调度 / 统计**：各数据域同步处理器与 payload 解析、操作记录/删除同步、缺失数据补数、同步进度与自动复制、备份分包与各表处理器、恢复与版本兼容、数据清理、调度器、统计
7. **传输网络层**：设备发现、直连/中转/存储连接、连接队列/重连/心跳、DH+AES 握手、消息分帧、中转服务端协议、WebDAV/S3/OSS 客户端、连接探活/网络变化/断开检测、配对握手
8. **设备页与文件传输**：设备列表/卡片/筛选/详情、添加设备/配对 PIN/二维码、文件发送页与待发文件、拖拽/外部文件入口、传输协议与接收保存、传输队列/进度/取消、发送窗口、文件浏览器、同步文件进度、应用选择
9. **通知/权限/引导/认证/更新/日志/调试/主题/i18n/工具**：通知服务器与通知行为、权限处理器与授权引导、用户引导、应用锁与自动重验、工作模式、应用更新与更新日志、日志查看/崩溃上报、DB 编辑器、调试页、许可证/帮助、翻译与语言切换、主题与材质效果、通用工具与渠道方法

---

## 1. 总体结论

核心业务链路（规则执行/Lua、剪贴板内容类型与分词、同步协议与备份分包、存储客户端、加密握手、权限/认证、i18n/主题）大部分已对齐。

主要问题集中在四类：

- **设置入口与配置兼容**：移动端大屏通用页可见性、Windows 开机启动旧快捷方式、旧配置备份 key 映射
- **页面状态与同步副作用**：规则详情切页签状态、设备重命名不同步、历史/规则同步清理与 ACK
- **文件收发历史统一入口**：本地记录语义被标成同步记录，误触发自动复制并绕过广播
- **备份恢复与传输层细节**：取消恢复挂起、存储同步提前 ACK、转发连接控制等

按你的确认结果调整后：**高优先级 16 项，中优先级二十余项，低优先级十余项**；另有若干已确认有意行为、已丢弃/忽略项不再计入缺陷。

---

## 2. 已确认有意 / 接受 / 丢弃 / 忽略（不再作为缺陷）

### 2.1 已接受的行为或有意实现

1. 历史弹窗热键唤出默认位置改为**下方优先**（空间不足回退上方）。
2. 设备连接/断开提示：**系统通知与托盘闪烁保持相互独立**（两者同时开启时都会触发；静默断开按独立逻辑保留）——仅需同步修改设置文案。
3. 历史文件删除保留新策略：不删本机发送源文件、不做跨端文件删除同步。
4. 同步历史自动复制采用新策略：只复制 id 不小于当前最新记录（剪贴板只前进），移除「每批仅首条复制」限制。
5. 应用自动检查更新改为每 2 小时调度（`runOnMissed=false`）。
6. 规则 `allowAddTag` 采用新语义：`postTags` 非空即允许追加标签，不再保留独立开关。
7. 远端规则/脚本模块版本不新时直接返回成功并 ACK，避免反复补推。
8. 历史「修改内容」仅对纯文本开放，不再允许修改 SMS/通知/富文本。
9. 备份恢复使用并发写库（Drift 底层单队列，无需额外串行写库方法）。
10. `historyGrid` 保持现状：不恢复设置/搜索入口、不恢复设备列数旧语义；**但旧配置/旧备份的 `showMoreItemsInRow` 值需映射到 `historyGrid`（见 3.11）**。
11. 传输发现四项变化全部接受：停止发现后组播监听常驻、已配对设备中转发现需先连中转、`connectForwardServer` 额外触发完整发现、候选按设备合并去重。
12. 统计/标签采用新口径：单用户模型、本机名 `localName`；`uid/displayName` 属于已废弃冗余字段。
13. 移除 dumpsys 来源监听、熄屏停止监听（重构提交第 36 条明确记录）；日志默认开启（设置页重构约定）。
14. Excel 导出图片列位置是**有意修复**：实际导出在内容列且正确，不再算缺陷。
15. 其余 UI 重做项（外观与偏好合并、QuickSettings 解散、关于页改单卡+帮助二级页、设置左栏版本号移除等）均按有意调整处理。
16. 图片瀑布流模式按用户裁决移除：「图片」分类统一与普通类型同样的卡片展示，`imageMode` / `historyImageColumnCount` 等死代码一并清理。

### 2.2 已确认丢弃 / 忽略

1. 卡片设备 Chip、标签 Chip 点击按条件筛选：**已丢弃功能，不需要实现**。
2. 历史弹窗位置只在隐藏时保存、异常退出丢最后位置：**忽略**（异常退出不管）。
3. 升级或恢复旧备份后旧 `nextCleanTime` 过期值不再读取、错过清理不补跑：**忽略**（非核心功能）。
4. 旧规则 JSON 导入导出/`RuleSettingPage` 已在 dev 标记 deprecated 且无入口，新实现未保留不视为回归。

---

## 3. 高优先级缺陷（16 项，建议优先修复）

### 3.1 【已修复】移动端大屏「通用」分区可见性不符合业务规则
- 现状：`lib/features/settings/enums/settings_section.dart:134-138` 对 `.general` 无条件返回 `false`；`lib/features/settings/pages/settings_tablet.dart:77,181-186` 虽有通用页分支但无入口。
- 期望（按你的补充）：
  - 桌面端与该项无关；
  - **移动端大屏 Android**：必须显示通用页，因为承载固定的环境工作卡和监听方式；
  - **移动端大屏 iOS**：仅当存在权限问题时展示通用页（权限卡需要展示）；若所有权限正常、权限卡不展示且通用页内容为空，则不展示通用。
- 影响：当前 Android 大屏无法进入通用页，Android 环境卡与监听方式不可达；iOS 大屏判断逻辑也缺失。
- 建议：`isSettingsSectionListVisible`/`isSettingsSectionAvailable` 针对 `.general` 按平台和权限状态计算可见性，不能一律隐藏。

### 3.2 【已修复】Windows 关闭开机启动不删除旧启动目录快捷方式
- 旧：`dev:lib/app/modules/settings_module/settings_page.dart:519-533` 调用 `setLaunchAtStartup(checked, true)`；`dev:lib/app/services/config_service.dart:1184-1205` 在 `deleteWindowsShortcut=true` 时清理 ProgramData/User Startup 快捷方式。
- 新：`lib/features/settings/pages/level2/settings_appearance_preference_page.dart:455-470` 只调用 `launchAtStartup.disable()`；`lib/core/settings/preference/appearance_settings_provider.dart:64-113` 只要扫描到旧快捷方式就判定启用，仅在系统项与快捷方式同时存在时删除。
- 影响：存在旧版快捷方式的用户关闭开关后刷新仍显示开启，快捷方式无法清除。

### 3.3 【已修复】截图 `.pending` 回退分支逻辑错误
- 旧：`dev:lib/app/services/clipboard_service.dart:187-222` 等待 `.pending` 目标文件出现，复制到缓存 `newPath` 后记录缓存路径并 `break`；`cp` 成功同样记录 `newPath` 并结束。
- 新：`lib/core/platform/android/screenshot_detect_provider.dart:143-176` 文件存在时直接 `_onScreenShotDetected(path)` 记录原图路径且不 `break`，会循环 5 次、每次间隔 2 秒重复触发；提权复制成功也记录原路径而不是缓存 `newPath`。
- 影响：首次入库会移动/消耗原图，后续 4 次事件因源文件不存在报错或重复入库。

### 3.4 【已修复】规则详情切页签行为回归；默认选中规则引用污染运行态
- 旧：`dev:lib/app/modules/rules_module/rules_page.dart:367-395` 右侧详情由选中项决定，与页签无关，切页签不销毁详情；`dev:lib/app/modules/rules_module/rules_controller.dart:214-228` 默认选中使用 `rules.first.copy()`。
- 新：`lib/features/rules/pages/rules_page.dart:59-93` 按页签直接切换右侧组件，会卸载详情；`lib/features/rules/pages/rule_list_view.dart:115-129` 切页签时未做未保存确认，也未保留详情；`lib/features/rules/pages/rule_list_view.dart:166-168` 直接把列表对象传给详情，`rule_detail.dart:149-158` 直接引用其集合字段。
- 你的补充：**切页签应只切换下方列表页，右侧详情保持不动**；未保存校验应只在点击具体卡片时触发；这是 `45f05096` 公共抽取引入的回归，行为要对齐旧版正确逻辑。
- 修复范围：
  1. 切页签不再卸载/重建右侧详情，也不触发未保存确认；
  2. 点击具体规则/脚本/模块卡片时才做未保存校验；
  3. 默认选中规则需使用副本或复制集合，避免未保存修改直接污染运行中的规则对象。

### 3.5 【已修复】历史弹窗显示/热键重定位抢占前台焦点
- 旧：`dev:lib/app/modules/views/windows/history/history_window.dart:148-151` 只 `show()` + `setAlwaysOnTop`，明确不调用 `focus()`（Windows 使用 `WS_EX_NOACTIVATE`），不打断当前应用输入。
- 新：`lib/core/platform/desktop/window/popup_window/popup_windows_provider.dart:65,214-225` 在 `toggle` 重定位及 `_show` 中对所有弹窗调用 `show()` + `focus()`。
- 你的确认：**仅历史弹窗需要不抢焦点**，其他弹窗（文件发送/托盘菜单等）可以保持聚焦。
- 建议：历史弹窗使用不激活显示并保留点击搜索框后激活交互；其他弹窗保持现状。

### 3.6 【已修复】设备重命名不再同步到其他设备
- 旧：`dev:lib/app/widgets/device/device_card.dart:371-386` 重命名成功后创建 `OperationRecord(Module.device, OpMethod.update, guid)` 并 `addAndNotify` 推送同步。
- 新：`lib/features/device/pages/device_page.dart:475-478,851-861`、`lib/features/device/widgets/device_detail_drawer.dart:199-208` 仅调用 `deviceProvider.addOrUpdate`；`lib/core/services/device/device_provider.dart:165-180` 只写 DB/内存，`device_sync_provider.dart:50-68` 只有接收侧。
- 影响：改名后其他设备永远拿不到 `customName`，补推也无法补回。

### 3.7 【已修复】文件收发历史应只做本地记录，却按同步记录写入并触发自动复制
- 你的补充：**文件收发历史只本地记录，不需要同步到其他端**；发送端发送完成后本地记录，接收端接收完成后本地记录。这是旧实现语义问题，新实现需要纠正，而不是继续走同步语义。
- 新实现问题：`lib/core/services/transport/file/file_transfer_provider.dart:210-225`、`lib/core/services/transport/file/receiver/file_receiver_provider.dart:325-350` 直接 `_historyDao.add`，并设置 `sync: true`、`emitDelta(HistoryDeltaEvent(fromSync:true))`。
- 影响：
  - `lib/core/services/history/sync_auto_copy_provider.dart:47-71` 对 `fromSync` add 执行 `copyContent`，桌面发送/接收文件会把文件路径写入剪贴板覆盖原内容；
  - `sync: true` 会把本地文件记录混作同步记录（影响按同步状态筛选等语义）；
  - 绕过 `HistoryRecorder` 统一入口，Android `sendBroadcastOnAdd` 历史广播丢失。
- 建议：使用「仅本地记录」的统一入口（等价旧 `addData(..., shouldSync=false)`）：不生成操作记录、不推送同步、`fromSync=false`（不触发同步自动复制），但保留 Android 新增历史广播等本地副作用。

### 3.8 【已修复】修改通知服务地址后配置不生效，并错误断开中转控制连接
- 旧：`dev:lib/app/modules/settings_module/pages/settings_forward_page.dart:289-294` 通过 `setNotificationServer` 写库后立即更新内存配置并 `reconnectWs()`。
- 新：`lib/features/settings/pages/level2/settings_forward_page.dart:230-237` 只写库、`ref.invalidate(forwardServerProvider)`、`unawaited(storageService.reconnectWs())`；`lib/core/services/transport/storage/storage_provider.dart:187,242,509,1181` 通过 `requireValue` 继续读旧配置。`invalidate(forwardServerProvider)` 触发 `_dispose()` 中 `disconnectForwardServer()`，会断开 server 模式控制连接且不自动重连。
- 影响：本次会话 WS 重连、通知服务版本探测、存储同步仍使用旧地址；server 模式控制连接被断开。

### 3.9 【已修复】历史删除同步不 ACK，重复写入也判失败，未知 method 当 update
- 旧：`dev:lib/app/modules/history_module/history_controller.dart:762-769,787-811` 删除成功即完成；`dev:lib/app/services/transport/socket_service.dart:1032-1066` 对可识别的 sync/missingData 监听器执行后统一 ACK。
- 新：`lib/core/services/history/history_sync_provider.dart:145-200` 删除分支固定 `return false`；重复 add/update 写入 0 行也返回 false；未知 method 走 `else` 分支被当作 update 处理（`history_sync_payload_parser.dart:75-82` 未校验 method）。`emitPendingAckFor` 只在返回 true 时执行。
- 影响：删除和重复记录长期无 ACK，对端 missingData 反复补推并重复执行级联；未来未知协议方法可能改写本地历史。

### 3.10 【已修复】存储同步在业务落库完成前就 ACK、写消费游标、报进度
- 旧：`dev:lib/app/services/transport/storage_service.dart:733-788` 逐个 `await listener.onStorageSync` 完成后再写 `storageSyncRecord` 并 ACK。
- 新：`lib/core/services/transport/storage/storage_provider.dart:823-881` 的 `_syncData` 调用 `_syncDispatcher.handleSync(message, source: ...)`（`sync_receive_dispatcher_provider.dart:79-113` 仅向异步流投递事件），随即在 `finally` 写 `storageSyncRecord`，`:825` 发送 ACK；`:686-701` 随即发出补数进度。
- 影响：业务 handler 未完成入库、失败或进程终止时，云端记录已被标记消费且已 ACK，数据无法再补拉，进度也会提前完成。

### 3.11 【已修复】备份恢复：旧配置 key 映射缺失 + 取消恢复残留 rid 导致挂起
- 旧配置 key 映射（按你的补充）：恢复旧备份时，对仍存在的配置语义做映射，例如 `showMoreItemsInRow` → `historyGrid`；因功能丢弃的键（如 `sourceRecordViaDumpsys`、`stopListeningOnScreenClosed`）直接忽略，不再报错。当前 `lib/core/services/backup/handlers/config_backup_handler.dart:38-49` 仍用 `ConfigKey.values.byName`，遇到旧键抛异常被吞掉，`showMoreItemsInRow` 丢失映射。
- 残留 rid 挂起（必须修）：`lib/core/services/backup/base_backup_handler.dart:36-50` 在取消时直接 `return`、不回调 `onDone`，但 `lib/core/services/backup/backup_provider.dart:228-238` 仍把返回的 rid 加入 `_restoreIds`；`:184-259` 重新恢复前不清空 `_restoreIds`；`:263-268` 完成条件要求 `_restoreIds` 为空，导致恢复可能永不完成。
- 建议：配置恢复对已知旧键做映射、未知/已丢弃键忽略；取消或跳过写库时也回调 `onDone`（或不要先登记 rid），并在每次恢复开始时清理 `_restoreIds`。

### 3.12 【已修复】通知监听解析来源时拿不到已安装应用列表
- 旧：`dev:lib/app/services/android_notification_listener_service.dart:72-74` 等待 `_sourceService.loadFuture`；`dev:lib/app/services/clipboard_source_service.dart:45-49` 在 `_loadInstalledApps` 完成后才 complete。
- 新：`lib/core/platform/android/android_notification_listener_provider.dart:159-180` 使用 `await _clipboardSourceState` 初始快照；`lib/core/services/clipboard/clipboard_source_provider.dart:102-113` 初始 state 固定 `installedApps: const {}`，已安装应用枚举在后台另起 Future 刷新。
- 你的补充：应对齐旧行为等待初始化完成（或改用 Riverpod `FutureProvider` await 初始化完成）；`0ae4f22c` 已做内存溢出修复，现在只读应用列表、图标在真正需要时才读取，因此等待列表加载不会重新引入 OOM。
- 影响：尚未写入 appInfo 表的应用通知解析不到来源，来源应用名/图标长期为空。

### 3.13 【已修复】接收远端规则/脚本模块变更时未清理本地旧操作记录
- 旧：`dev:lib/app/handlers/sync/rule_sync_handler.dart:61-81`、`script_module_sync_handler.dart:58` 应用远端 add/update/delete 后调用 `opRecordDao.deleteByDataWithCascade`。
- 新：`lib/core/services/rules/rule_sync_provider.dart:47-73`、`lib/core/services/rules/script_module_sync_provider.dart:47-73` 只写实体表并更新内存，不处理本地 `OperationRecord`。
- 影响：多端删除/新增交错时，本地残留的 delete 操作记录补推可能删除其他设备的新版本规则，存在数据丢失风险。
- 建议：应用远端变更后调用 `_opRecordCleanup.deleteByDataWithCascade`。

### 3.14 【已修复】文件发送弹窗隐藏/关闭未清空待发文件
- 旧：`dev:lib/app/modules/views/windows/file_sender/online_devices_window.dart:83-86` 隐藏/关闭时清空待发文件。
- 新：`lib/features/file_transfer/pages/send_window.dart:181-226` 隐藏后保留草稿（仅重置设备选中）。
- 你的确认：**恢复旧行为，隐藏/关闭即清空待发文件**。

### 3.15 【已修复】发送设备候选未过滤版本不兼容设备
- 旧：`dev:lib/app/modules/splash_module/splash_controller.dart:318,551`、`dev:lib/app/modules/views/windows/file_sender/online_devices_page.dart:124-137` 使用 `compatibleOnlineDevices`。
- 新：`lib/features/file_transfer/providers/send_compose_provider.dart:121,139`、`lib/features/file_transfer/widgets/send_compose_widgets.dart:67` 使用全部 `onlineAndPairedList`。
- 你的确认：**恢复仅列出兼容版本的在线设备**。

### 3.16 【已修复】macOS 启用了应用自绘标题栏
- 旧：`dev:lib/app/widgets/base/custom_title_bar_layout.dart:51` 自绘标题栏仅 `PlatformExt.isDesktop && !Platform.isMacOS`，macOS 使用系统标题栏。
- 新：`lib/app_title_layout.dart` 无 macOS 排除，`lib/core/startup/app_startup_provider.dart:198` 对桌面统一设置 `TitleBarStyle.hidden`。
- 影响：macOS 自绘标题栏可能与系统 traffic lights 重叠。
- 你的确认：**恢复 macOS 系统标题栏**。

---

## 4. 中优先级缺陷（按域整理）

### 4.1 配置与设置
- **【已修复】Android 历史悬浮窗默认仍锁定位置**：新 `lib/core/settings/float/float_window_settings_provider.dart:15` 默认 `false`，旧默认 `true`（`dev:lib/app/services/config_service.dart:693`）；模型默认也不一致，需恢复 `true`。
- **【已修复】ignoreShizuku 读写链与授权引导缺失**：`ignoreShizuku` 仅保留枚举，无读取/写入；`ShizukuPermissionHandler` 无实例化点，“不再提示”功能丢失，旧用户重启仍会弹。启动时从配置恢复忽略标记，授权恢复流程接入引导弹窗并支持落库。
- **【已修复】Android 10 以下默认工作模式未写入**：`lib/features/guide/providers/guide_bootstrap_provider.dart:47-68` 的 `_applyLegacyWorkingMode` 被标 todo 并跳过；`clipboard_settings_provider.dart:27-29` 默认 `EnvironmentType.none`，pre-10 监听链路不可用。
- **【已修复】Shizuku binder 断开/自动恢复失败行为**：新 `clipboard_service_provider.dart:177-232` 仅打日志，缺少 `markShizukuUnavailable()`、恢复失败弹窗与 `androidEnvironmentStatusProvider` 刷新。
- **【已修复】中转检测失败行为**：`lib/core/services/transport/socket/forward/forward_message_handler.dart:18-26` 写 `.enableForward=false` 后刷新了 `discoverySettingsProvider` 而非 `forwardSettingsProvider`，内存配置仍保持中转启用。
- **【已修复】`excludeFormat` 设置路径**：`lib/features/settings/pages/level2/settings_clipboard_page.dart:200-202` 写库并 refresh 后又调用 `clipboard_service_provider.dart:112-124` 再次写库，且内部 `ref.invalidate` 未等待 `.future`（违反 AGENTS 4.7）；需去掉重复写库并按 `final _ = await ref.refresh(...future)` 等待。

### 4.2 历史记录
- 【已修复】筛选确认后无条件进入搜索态（清空全部条件也进入 top100 搜索），一次确认还重复触发查询（`lib/features/history/widgets/filter/filter_dialog.dart:86-88`、`search_provider.dart:259-276`）。
- 【已修复】搜索框失去 200ms 防抖，按键立即入串行 300ms 查询队列；提交又额外触发查询，中间出现旧关键词结果/loading 闪烁（`history_filter.dart:164-167`、`search_provider.dart:146-164`）。
- 【已修复】小屏历史详情丢失非图片文件分享、来源新增/清除入口（`history_detail_sheet.dart:96-107`；旧 `clip_detail_dialog.dart:240,257` 提供）。
- 【已修复】多选使用 `Set<History>` 且按全部字段判等（`history_multi_selection_controller.dart:25,100-103`）；同步/置顶/修改生成新对象后选中项被 `removeMissingItems` 静默移除。
- 【已修复】同步新增历史直接写 DAO，绕过旧 `addData` 的 `recordMaxLength` 校验、Android 新增广播、缺失来源 `reqAppInfo`、sms/notification 默认标签（`history_sync_provider.dart:169-201`）。

### 4.3 规则与脚本
- 【已修复】详情保存规则后未调用 `ensureSmsSyncReady`（`lib/core/services/rules/rules_provider.dart:640-678`）；把启用规则改为 `onSms` 触发后不会启动短信监听或引导授权（列表批量保存路径有调用）。
- 【已修复】规则/模块详情远端同步更新当前打开的同 id 项时表单不刷新（旧 `didUpdateWidget -> updateStateData/updateState` 被移除）。
- 【已修复】规则详情来源名称仅在初始化时读一次 `clipboardSourceProvider`，来源信息晚到或同步更新后可能停留在 appId 占位（旧有 `isNotExistAppInfo` + 收到 appInfo 后刷新链路）。

### 4.4 传输网络
- 【已修复】熄屏自动断开只断开普通连接，不关闭中转控制连接（`lib/core/services/transport/socket/session/session_provider.dart:130-136`；旧 `disConnectAllConnections` 会 `disConnectForwardServer`）。
- 【已修复】重连从直连转向中转时丢失 1200ms 错峰延迟与 token 取消校验（`reconnect_provider.dart:94-137`）。
- 【已修复】入站直连握手使用启动时 `_localBaseInfo` 快照（`direct_provider.dart:87-92`、`secure_socket_server.dart:50`）；运行时修改本机名/DH 密钥后入站仍用旧配置，可能握手失败。
- 【已修复】断开中转服务器时未 cancel 旧 `_forwardConnectTokenSource`（`forward_server_provider.dart:284-295`），在途连接可能在主动断开后重新挂上 `_forwardClient`。
- 【已修复】发送消息入口丢失 `minVersion` 兼容过滤（`message_sender_provider.dart:33-76`、`session_provider.dart:591-608`；旧 `socket_service.dart:1871-1879` 有校验）。
- 【已修复】设备页离线存储设备重连/取消配对用 `protocol ?? .direct`，离线时 registry 无协议，WebDAV/S3 设备被误走 Socket 直连（`lib/features/device/pages/device_page.dart:557-596`）。
- 【已修复】发送 `ackSync` 后未清理 `pendingStorageAck` 队列（`ack_sync_consumer_provider.dart:29-40`；旧 `ack_sync_sender.dart:19-21` 会 `removeByKey`）。

### 4.5 设备 / 文件 / 平台
- 【已修复】QR 扫描页未在 dispose 释放相机控制器与扫描订阅（`lib/features/qr_scanner/pages/qr_code_scanner_page.dart:23-91`）。
- 【已修复】根 Provider（`appPathsProvider`/`appDbProvider`/`materialEffectsSettingsProvider`/主题）读取失败时无错误界面，桌面主窗口保持隐藏（`lib/main.dart:43-46`、`lib/app.dart:103-114`；旧 `showErrorInfoOnStartFailed` 会显示主窗口并 `runApp` 错误页）。
- 【已修复】iOS 启动时未恢复画中画：`app_startup_provider.dart:174-176` 仅处理 Android；旧 `splash_controller.dart:168-175` 会在启动时按 `enablePIP` 复制默认视频并 `startPIP`。

---

## 5. 低优先级与细节问题

- 【已修复】脚本模块备份载荷丢失 `isNewData`，新备份给旧版本恢复会报错（`lib/core/services/backup/handlers/script_module_backup_handler.dart:27-31`；应改用 `scriptModuleToSyncPayload`）。
- 【已修复】DB 编辑器表名按钮/SQL 补全只使用 `allTables`，不含视图 `VHistoryTagHold`（`lib/features/db_editor/pages/db_editor_page.dart:148-250`；旧合并 tables+views）。
- 【已修复】添加设备连接中取消按钮被禁用，连接卡住时无法关闭弹窗（`lib/features/device/widgets/add_device_dialog.dart:331-341`；旧支持取消）。
- 【已修复】历史修改内容后 `HistoryRecorder.latest` 未刷新（`history_modify_provider.dart:72` 走 `emitDelta`，绕过 `_maintainLatest` 中 add/delete 维护逻辑），复制相同内容可能误判重复。
- 【已修复】主窗口移动端双击复制/打开文件行为丢失（`history_list_view.dart:389` 仅弹窗启用双击；旧移动端主列表支持）。
- 【已修复】图片预览 `onlyView/single` 参数未接入新卡片，已按弹窗/文件条件恢复接入（`history_card_content.dart`）；`imageMode` masonry 模式按用户裁决移除，图片分类统一普通卡片展示，相关死代码已清理。
- 【已修复】启动未清理更新下载目录残留（旧 `splash_controller.dart:148-152` 启动递归删除）。
- 【已修复】`CronSchedule` 未清零 base 秒字段，cron 首跳最多晚 59 秒且与界面预览不一致（`lib/core/scheduler/schedule/cron_schedule.dart:22-24`）。
- 【已修复】存储 `start()` 失败后 `_started` 未复位（`storage_provider.dart:430-504`）。
- 【已修复】中转消息入口无条件解引用 `navigatorKey.currentContext!`，启动早期收到 ping 会抛异常并可能影响心跳判定（`forward_server_provider.dart:315`）。
- 【已修复】Debug 构建默认端口少了 `-1` 偏移（`lib/core/settings/discovery/discovery_settings_provider.dart:13` vs 旧 `config_service.dart:661-662`）。
- 【已修复】设置搜索丢失语言名称/编码别名（English、简体中文、en_US 等）。
- 【已修复】设备连接提示改为独立语义后，设置文案中“启用托盘闪烁后不再用系统通知”的表述需同步修改（`lib/l10n/arb/app_zh.arb:2975` 附近及英文对应词条）。
- 【已修复】发送队列任务设备名使用原始 `devName`，设备重命名后发送任务行仍显示旧名（接收侧已用自定义名）。

---

## 6. 待联调 / 技术确认点（保留，你后续自行测试）

- WebDAV 旧配置 `baseDir` 若保存的是 href 百分号编码路径，新客户端按明文路径再编码可能双重编码，需要迁移/联调确认。
- `ForwardSendFileMsg` 仅保留少量字段，缺少旧 baseMsg 的 `devName/platform/appVersion`，需确认中转服务器是否依赖。
- 存储 `_updateBaseInfo` 中 `devName` 被本机名覆盖，与旧写入值有细微差异。
- 新同步分发对未注册模块/解析失败直接不确认（旧对 `module != unknown && opId != null` 一律确认），除 delete 外可能是有意收紧。
- 调试页工具集整体替换：旧通知测试、监听开关、文件浏览、DB 入口等与新弹窗演示、清设备、触发记录、缺失数据请求不一致，需确认是重做还是待补齐。
- 退出热键新实现先等待 2 秒通知再退出（旧立即退出，2 秒仅用于延时取消通知），可能拖慢退出。
- 自绘托盘菜单未拼接快捷键描述（系统托盘菜单有描述）。
- Linux 托盘双击不再显示主窗口（注释说明与托盘宿主行为有关）。
- `firstStartup` 桌面端不再清除（旧全平台清除）；`rules_provider.dart:213-229` 在启动预加载阶段执行 `ensureSmsSyncReady(showDialog: true)`，Android 开启短信同步且缺权限时可能在 Splash 阶段弹引导。
- `sendMissingData` 去掉旧每条 50ms 发送间隔，大批量补数压力变化。
- 自动复制旧版「每批首条」与同步进度服务的批次标记移除（已按你的确认接受新策略，但存储并行补数下可能一次复制多条，后续如遇体验问题再评估）。
- 历史筛选详情弹窗原“清除该组”按钮改为整体重置，属交互简化。

---

## 7. 已核对未发现问题的域（摘要）

- **启动/窗口/托盘/热键**：主窗口尺寸/居中/最小宽度/标题栏隐藏/最小化启动/关闭隐藏/真正退出清理（注销热键、恢复 Win+V、关闭弹窗、退出）、单实例、Win+V 注入与接管恢复、热键注册/保存/冲突/释放、托盘菜单/图标/闪烁防覆盖、系统主题同步、路径配置、旧 sqlite 定位与 drift schema 迁移/视图、亮灭屏/锁屏事件、多窗口共享与弹窗路由。
- **剪贴板/规则/Lua**：监听方式切换、内容类型解析与复制、图片 MD5 去重、最大长度本地校验、分词服务与词典下载、来源库刷新/图标、规则执行语义、Lua 宿主 API/沙箱/模板/补全词条、规则测试面板 60s 超时、数据库迁移、短信权限流程（除保存单条遗漏）、历史自定义脚本链路。
- **传输/存储**：分帧协议、DH 2048/AES 握手、未配对拒绝、设备 ID 生成、配对码/超时/取消、WebDAV/S3/OSS 上传下载删除/存在性/createDir/取消/超时、存储探活修复（CLOSE_WAIT、直连接管、grace period、cloudDeviceIds）、网络切换防抖与重连、中转注册/心跳/文件转发基本协议。
- **同步/备份/清理/统计**：备份包 4 字节小端分包、版本文件先行、各表 handler 字段与旧兼容（脚本模块 `isNewData` 除外）、同步 parser 兼容、tag/device/scriptModule/script 同步幂等、操作记录生成与清理、清理配置 JSON 编码、手动清理过滤/计数/级联、统计 SQL 与图表分桶。
- **设备/文件传输**：设备页筛选/网格/发现动画、添加设备校验、配对流程、连接卡/协议标签、发送/接收三种协议与重名处理、文件夹相对目录、取消与半成品清理、接收通知/媒体扫描、待发文件校验、拖拽与外部文件入口、文件浏览器、应用选择页、图片保存路径与相册。
- **权限/认证/主题/i18n/日志/更新**：各权限处理器、应用锁（启动锁、前后台/亮屏重验、MD5 密码、生物识别、防截屏）、明暗/系统主题、材质效果、en/zh ARB 键集合一致且 `@key.description` 完整、日志列表/详情/高亮/查找/清理、更新日志/许可证/帮助、Android Channel 方法映射。

---

## 8. 建议修复顺序

1. **数据一致性与同步确认**：3.7 文件收发历史仅本地记录、3.9 历史同步 ACK、3.10 存储同步 ACK 时序、3.13 规则同步清理 op record。
2. **配置与备份**：3.1 移动端大屏通用页可见性、3.2 Windows 开机启动、3.8 通知服务配置刷新、3.11 旧配置 key 映射与取消恢复挂起。
3. **高频交互回归**：3.3 截图 pending、3.4 规则详情切页签与默认选中状态、3.5 历史弹窗不抢焦点、3.6 设备重命名同步。
4. **已确认需恢复/修复的行为**：3.14 发送弹窗清空草稿、3.15 发送设备兼容过滤、3.16 macOS 系统标题栏、4.1 中标注已确认修复的 5 项（悬浮窗默认锁定、Android 10 以下工作模式、Shizuku binder 失败行为、中转检测失败刷新、excludeFormat 写库刷新）。
5. 其余中/低优先级及第 6 节待联调项按模块分批处理。
