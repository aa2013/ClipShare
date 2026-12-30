# 1. 项目概览

> todo

# 2. 环境与命令

> todo

## 2.1 本地依赖覆盖

fork 了 `pubspec.yaml` 中的某个插件并在本地开发时，用 `pubspec_overrides.yaml` 的 `dependency_overrides` 指向本地路径做覆盖，不要直接修改 `pubspec.yaml` 里的依赖声明。

```yaml
dependency_overrides:
  clipshare_ui:
    path: ../clipshare_ui
```

`pubspec_overrides.yaml` 已被 `.gitignore` 忽略，属本机配置。

# 3. 开发原则


## 3.1 理解优先

* 修改代码前必须先理解现有实现。
* 优先分析调用链、影响范围和上下文。
* 不要在未理解业务和代码的情况下进行大范围重构。
* 遇到同名方法、重载、接口实现时，必须确认实际调用路径。

## 3.2 优先复用

* 优先复用已有接口、方法、组件和工具。
* 不允许随意创造新的接口或重复实现已有逻辑。
* 项目中存在可复用实现时，必须优先复用。

## 3.3 配套修改完整

* 修改代码时必须结合上下文分析影响范围。
* 不允许遗漏相关配置、调用方、测试、文档、常量等配套修改。

## 3.4 去重保留差异

合并重复代码时，两处若存在不一致（数值、样式、文案），按可能有意的差异处理：保留各自现状，把差异上报，不擅自统一。

# 4. 代码风格与规范

## 4.1 注释要求

所有新增或修改的代码必须添加适当的注释

### 必须添加的注释

* 新增方法
* 实质修改的方法
* 复杂逻辑
* 业务规则
* 边界条件
* 非显而易见的实现
* 外部系统限制
* 长期存在的不变量

简单私有辅助方法也需要说明：

* 方法用途
* 关键参数

### 禁止添加的注释

不要添加：

* 本次修改原因
* 词语解释
* 显而易见的代码行为
* 无意义注释，例如：
    * 给变量赋值
    * 调用方法
    * 判断是否为空

如果可以通过：

* 更好的命名
* 更好的结构
* 更好的文案

解决歧义，应优先修改代码，而不是增加注释。

### 严禁废话注释

修改或重构方法时，不得写入修改/重构原由，保持注释的整洁、简洁、专一、单调：

* 不写"本次改为……""重构为……""原先是……"等版本叙述。
* 不写"为什么这样改""为了修复……"等变更动机。
* 注释只描述代码当前的用途与行为，不描述它过去或未来的样子。
* 只写有长期维护价值的注释，不要写仅短期/短视的注释显得为了注释而注释

## 4.2 常量要求

对于多次使用且有业务意义的字面量，必须提取为常量。

包括：
* 数字
* 字符串
* 业务编码
* 状态值

禁止出现重复的 Magic Number / Magic String。

## 4.3 格式化

**禁止执行：**

```bash
dart format
```

因为 dart 自带的格式化在长代码下会格式化的十分丑陋

## 4.4 代码风格

### 4.4.1 链式调用对齐 

对于链式调用，应该为后续每一个链式方法换行并对齐：

```dart
final list = originList.where((item) => item.ok)
              .map((item) => item.toInt())
              .where((item) => item > 0);
```

### 4.4.2 短调用优先 

对于较长的调用，应该提前抽取为变量，不要在一行内有过长的调用链：

```dart
// 不要这样：
// final result = variable.someFunction().requireValue.field;
// 应该这样：
final xxx = variable.someFunction();
final value = xxx.requireValue;
final field = value.field;//或者 final field = xxx.requireValue.field;

```

### 4.4.3 禁止同行写法

**每一个 if 块** 不能单行与 if 同行，必须使用单独的块换行，例如

**不要**
```dart
if (success) return;
```
**必须**
```dart
if (success) {
  return;
}
```

### 4.4.4 build_runner 原则

执行 dart run build_runner build 生成riverpod代码的时候，使用过滤器仅生成指定的文件而不是所有都生成，如果误生成了其他的代码，请回滚

### 4.4.5 简化字段调用

如果有某个对象的字段多次使用应该把他提取出一个新变量，例如

```dart
if (event.method != .update && event.method != .delete) {
  return false;
}
```

应该改成

```dart
final method = event.method;
if (method != .update && method != .delete) {
  return false;
}
```
### 4.4.6 riverpod 提取内部getter

provider/notifier 类内的 ref.read(xxx) 一律提成内部getter，单次使用也要提，类内已有 getter 区的追加到该区

```dart
AndroidChannelNotifier get _androidChannel => ref.read(androidChannelProvider.notifier);
```

边界：

* provider/notifier 类内：一律内部getter
* 函数式 provider / 顶层函数：无法提类getter，用局部变量；同一方法内多处使用时合并提取到分支外层（ref.read 无副作用，提前读取等价）
* Widget/State 回调：回调内提取局部变量，先取变量再调用
* Widget/State 内同一个 provider 的读取样板出现多次：提成 State 内部 getter，回调里直接用 getter

```dart
HistoryLocatorState get _locatorState => ref.read(historyLocatorProvider(context.popupWindowId));

HistoryLocatorNotifier get _locator => ref.read(historyLocatorProvider(context.popupWindowId).notifier);
```

允许形式（read 后单跳）：

```dart
final x = ref.read(p).requireValue.field;
await ref.read(p.future);
final language = ref.watch(languageProvider).when(...);
```

违规形式（read 后两跳及以上，禁止出现）：

```dart
ref.read(p.notifier).someMethod();
ref.read(p).requireValue.a.b;
```

### 4.4.7 调用替换

Platform.isXXXX 统一替换为 core/constants/platform_constants.dart 中的getter

### 4.4.8 禁止无意义折行

短语句、短表达式、短 getter、短赋值必须保持一行，不要为了换行而换行。

* 禁止在 `=`、`=>` 后把短表达式单独折到下一行；
* 禁止把本可一行的条件、调用参数拆成零散多行；
* 短条件不在 `&&`、`||` 处拆行，`as` 等收尾不单独悬到下一行；
* 确需折行时按 4.4.1 链式对齐，或按语义分组并统一缩进，禁止续行缩进随意跳动。

**不要**
```dart
HistoryScriptOverridesNotifier get _scriptOverrides =>
    ref.read(historyScriptOverridesProvider.notifier);

final changed =
    updated.content != base.content || updated.extracted != base.extracted;

_recentHistories.replaceFirst((item) => item.id == history.id,
    history);

if (targetId == null ||
    !locatorState.list.any((item) => item.id == targetId)) {

final boundaryBox = _contentBoundaryKey.currentContext?.findRenderObject()
    as RenderBox?;
```

**必须**
```dart
HistoryScriptOverridesNotifier get _scriptOverrides => ref.read(historyScriptOverridesProvider.notifier);

final changed = updated.content != base.content || updated.extracted != base.extracted;

_recentHistories.replaceFirst((item) => item.id == history.id, history);

if (targetId == null || !locatorState.list.any((item) => item.id == targetId)) {

final boundaryBox = _contentBoundaryKey.currentContext?.findRenderObject() as RenderBox?;
```

### 4.4.9 禁止复制相似方法

需要与现有方法“差不多”的方法时，给现有方法加参数复用，不复制一份再改字段；成对的镜像操作合成一个带方向参数的方法。

差异只是“取哪个值”（方向、字段、回调）时合并；差异是“做什么”（流程不同）时保留两个方法，只把公共段落抽成第三个方法。

**不要**
```dart
Widget _buildSelectionCount(BuildContext context, int loaded) {
  return Text(l10n.historySelectedOf(_selectionController.selectedCount, loaded));
}

Widget _buildLocateSelectionCount(BuildContext context, int loaded) {
  return Text(l10n.historySelectedOf(_locateSelectionController.selectedCount, loaded));
}
```

**必须**
```dart
Widget _buildSelectionCount(BuildContext context, int loaded, HistoryMultiSelectionController controller) {
  return Text(l10n.historySelectedOf(controller.selectedCount, loaded));
}

Future<void> loadNewer() => _loadPage(.newer);

Future<void> loadOlder() => _loadPage(.older);
```

### 4.4.10 重复的组件构造提成方法或小组件

同一个组件带同一组参数在多处构造时，类内提成构建方法；跨组件共用时提成更小的组件，差异用参数表达。

**不要**
```dart
// 三处各自原样写一遍
HistoryLocatorHeader(
  onBack: _returnToSearchDirect,
  selectionEnabled: _locateSelectionController.enabled,
  onToggleSelection: _toggleLocateSelection,
),
```

**必须**
```dart
/// 定位态内嵌头部：返回搜索、标题与多选入口。
Widget _buildLocatorHeader() {
  return HistoryLocatorHeader(
    onBack: _returnToSearchDirect,
    selectionEnabled: _locateSelectionController.enabled,
    onToggleSelection: _toggleLocateSelection,
  );
}
```

### 4.4.11 重复的派生判断收敛到模型

同一个基于模型数据的判断或计算在多个方法、多个文件里重复时，提成该模型上的 getter，不在各处重写。

**不要**
```dart
if (targetId != null && locatorState.list.any((item) => item.id == targetId)) {
  _highlightedHistoryId = targetId;
}

final targetIndex = list.indexWhere((item) => item.id == targetId);
```

**必须**
```dart
// 模型内
bool get hasTarget => target != null;

int get targetIndex => list.indexWhere((item) => item.id == targetId);
```

## 4.5 模型与枚举归属规范

**分层依赖方向**（lint 强制）：`features → core → shared`，禁止反向依赖。

**归属规则**（按顺序判断，命中即停）：

+ **默认跟随领域**：模型/枚举只被一个领域消费时，放该领域目录内（core 服务域：`core/services/<域>/`；UI 独有：`features/<feature>/`）。
+ **下沉 shared 仅限跨域共用**：被 ≥2 个领域共用、构成公共领域词汇、明显与业务无关的通用项时，才放 `shared/enums/`、`shared/models/`。
+ **先领域内，后下沉**：出现第二个消费域时再迁移下沉，迁移时保持原位置 re-export 或一次性改完引用。

**目录组织**：领域内模型/枚举放 `enums/`、`models/`、`utils`、`constants`、`extensions` 子目录，不在领域根目录平铺；一个类型一个文件

## 4.6 自定义 analyzer 插件（依赖方向 lint）

分层依赖方向由 `tools/clipshare_dependency_lint` 本地插件强制，规则 `dependency_direction` 与 `default_text_style_font_rule` 均按 ERROR 级别报告。

**关键注意事项**：

* 插件的 `analysis_server_plugin` 与 `analyzer` 依赖版本必须与项目 Flutter 内置分析服务器自洽；升级 Flutter / Dart 后必须同步核对插件 `pubspec.yaml`，并重新执行 `dart pub get`。
* 分析服务器加载插件时会按其自身要求的 `analysis_server_plugin` 版本反查本插件。依赖无法解析时，插件会被**静默跳过**，规则完全不参与分析，`dart analyze` 与 IDE 均显示“无问题”，且不一定是缓存问题。
* 因此**不允许仅凭 `flutter analyze` / IDE 全绿就判定分层依赖合规**。怀疑规则失效时，必须用 `dart analyze --verbose <一个已知违规文件>` 检查输出中是否出现 `An error occurred while executing an analyzer plugin`。
* 修改插件代码或依赖后，必须验证：插件包自身 `dart analyze` 通过、`dart test` 通过，且对一个已知违规文件能实际报出 `dependency_direction`。
* 插件包的 `analysis_options.yaml` 必须保留，用于终止向上查找，避免继承项目根配置中的 `plugins` 段导致插件递归加载。
* 手工编辑插件 `pubspec.yaml` 时注意保持 UTF-8 编码，避免中文描述乱码。

## 4.7 配置项 provider 的旧值问题

配置项 provider（core/settings 下 `Future<T>` 形式）失效重建需等待 build 内的异步操作（DB 查询）完成；重建完成前 `ref.read(provider).requireValue` 不报错，而是静默返回旧值（riverpod 3 返回携带旧值的 loading 态），后续服务与页面将拿到过期配置。

### 规则

**配置项写库后，对应 provider 的重建一律使用 `final _ = await ref.refresh(xxxProvider.future);`，禁止 `ref.invalidate`。** 不以"后续是否有读取"为条件做判断——间接消费（服务内部读取、completer 交还控制权后调用方读取）难以逐一识别，统一强制。

```dart
// 不要：invalidate 后立即启动服务，服务读到旧配置被守卫静默跳过
await configDao.addOrUpdate(.forwardWay, way.name);
ref.invalidate(forwardSettingsProvider);
unawaited(storageService.restart());

// 要：等待重建完成后再启动
await configDao.addOrUpdate(.forwardWay, way.name);
final _ = await ref.refresh(forwardSettingsProvider.future);
unawaited(storageService.restart());
```

### 边界与配套

* 同步 Notifier（build 返回非 Future 值，无 `.future`）无旧值窗口，保持 `invalidate`（纯重建语义），不套用 refresh 模板。
* `ref.refresh(...)` 返回值必须接收为 `final _ =`，裸调用会触发 "The value of 'refresh' should be used" 告警。
* refresh 前写库必须已 `await` 完成，否则重建读 DB 与写库竞态，拿到的仍是旧值。
* `await refresh` 构成新的 async gap，其后使用 `context`/`ref` 前需重新检查 `mounted` / `context.mounted`。

## 4.8 ARB 元数据规范

* 每个词条（消息 key）在 `lib/l10n/arb/` 的各语言 ARB 中都必须有对应的 `@key` 元数据，且 `@key.description` 必填，不允许缺失。
* `@key.description` 按语言分别维护：`app_xx.arb` 写写对于的语言的描述。
* `@key.description` 说明词条在当前代码中的用途、展示位置或语义，随代码行为同步更新，不要写成文案的机械翻译。
* `placeholders` 属于结构元数据，只维护在 gen-l10n 模板 `app_en.arb` 的 `@key` 中；非模板语言 ARB 的 `@key` 只保留 `description`。
* 新增或修改词条时，需同时补齐各语言 ARB 的文案与对应语言的 `description`，修改后执行 `flutter gen-l10n` 更新 `lib/l10n/gen/`。

## 4.9 扩展目录与复用

写工具方法前先查下方清单，目标类型已有扩展则复用；缺成员时追加到对应文件，不新建同类扩展、不重复实现。

* 新增/删除/移动扩展文件或扩展声明时，同步更新本清单。
* 归属沿用 4.5：`shared/extensions` 只放无业务语义的通用扩展；领域内扩展放领域目录的 `extensions/` 子目录，出现第二个消费域再下沉。
* `MediaQuery.of(context)` / `Theme.of(context)` 这类长链调用一律走 context 扩展 getter（`ContextExtension`）；反复出现的长链调用主动补 getter。
* 扩展测试放在 `test/` 下与 `lib/` 镜像的路径（现有 `test/shared/extensions`、`test/core/extensions`、`test/core/database/extensions`）。

**`lib/shared/extensions/`**

* `cancellable_extension.dart`：`CancellableStreamExt` / `CancellableFutureExt`，流与 Future 的令牌取消
* `clipboard_listener_way_extension.dart`：`ClipboardListeningWayExt`，剪贴板监听方式（第三方枚举）的名称与图标
* `color_extension.dart`：`ColorExtension`，颜色加深、变亮、混合
* `context_extension.dart`：`ContextExtension`，屏幕尺寸与朝向、大屏/小屏判定、主题与明暗模式、弹窗窗口标识
* `keyboard_key_extension.dart`：`PhysicalKeyboardKeyExt` / `HotKeyModifierExt` / `KeyboardKeyExt` / `HotKeyExt`，按键修饰键判定、键名显示、快捷键描述
* `list_extension.dart`：`ListExt` / `ListEquals` / `IterableExt`，列表分片、分组、去重、逐项比较、插入分隔符
* `number_extension.dart`：`NumberExt` / `IntExt` / `DoubleExt`，区间判断、时长与文件大小文案、EdgeInsets/Radius/Duration 简写
* `platform_extension.dart`：`PlatformType`（extension type），平台名常量
* `re_editor_extension.dart`：`CodePromptExtension` / `TextStyleExtension` / `CodeAutocompleteResultExt`，编辑器补全项展示与匹配高亮
* `size_extension.dart`：`SizeExtension`，尺寸转 `宽x高` 文本
* `string_extension.dart`：`StringExt` / `StringNilExt` / `CodeAutocompleteCharactersExtension`，路径规范化、IP/域名/端口等格式校验、正则匹配、忽略大小写比较、前后缀裁剪、MD5、打开链接
* `target_platform_extension.dart`：`TargetPlatformExt`，Flutter 平台枚举转项目支持平台
* `time_extension.dart`：`DateTimeExt`，日期格式化、相对时间文案、时间范围判断

**`lib/core/extensions/`**

* `context_extension.dart`：`ThemeContextExtension`，验证码输入框主题与主题切换（切换时同步系统栏样式）；同文件含系统栏透明沉浸的顶层入口函数
* `database_extension.dart`：`AppDatabaseExt`，执行原生 SQL 查询
* `file_extension.dart`：`DirectoryExt` / `FileExt`，路径规范化、文件名与扩展名解析、重名序号、文件 MD5、媒体文件判定、在系统文件管理器中打开、Windows 快捷方式查找与删除
* `history_data_extension.dart`：`HistoryDataExtension`，历史记录的复制类型映射与复制到剪贴板
* `paste_window_result_extension.dart`：`PasteWindowResultExtension`，粘贴窗口结果（第三方枚举）的名称
* `ref_extension.dart`：`AppDbRefExtension` / `AppDbWidgetRefExtension`，经 `Ref` / `WidgetRef` 直取数据库实例与各表 DAO
* `rule_extension.dart`：`RuleItemExt`，规则领域对象转数据库行对象

**`lib/core/database/extensions/`**

* `history_extension.dart`：`HistoryExt`，历史记录的类型判定、可修改判定、展示时间与大小、通知内容解析；同文件含排序比较器与去重键

**`lib/core/services/transport/extensions/`**

* `storage_config_extension.dart`：`S3ConfigExt` / `WebDAVConfigExt`，存储配置转对应存储客户端

**`lib/features/settings/extensions/`**

* `clipboard_env_type_extension.dart`：`ClipboardEnvTypeExtension`，剪贴板环境类型（第三方枚举）是否可切换监听方式
* `theme_mode_extension.dart`：`ThemeModeExtension`，主题模式名称

**与定义同文件、不在 `extensions/` 目录的扩展**

* `core/database/tables/device.dart`：`DeviceExt`，设备展示名；同文件含空设备占位构造
* `core/database/tables/app_info.dart`：`AppInfoExt`，来源应用图标解码与内容比较
* `core/database/tables/rule.dart`：`RuleExt`，规则行对象拷贝与转领域对象；同文件含同步载荷转换与空规则占位
* `core/database/tables/script.dart`：`ScriptExt`，脚本行对象拷贝与转领域对象；同文件含适用类型编解码、同步载荷转换与空脚本占位
* `core/database/tables/script_module.dart`：`ScriptModuleExt`，脚本模块的运行时新建状态与拷贝；同文件含同步载荷转换与空模块占位
* `core/database/app_database.dart`：`AppDatabaseSchema` / `AppDatabasex` / `Migratorx`，表与视图名称、字段是否存在查询、幂等加列（schema 迁移用）
* `core/services/permission/permission_handler_facade.dart`：`PermissionFacadeActions`，权限状态查询与请求（非移动端一律按未授权）；同文件含打开应用系统设置页
* `core/settings/forward/forward_server_status.dart`：`ForwardServerStatusExt`，中转状态的展示颜色与名称

## 4.10 新增设置项的预热

`core/startup/app_startup_provider.dart` 的 `preloadFutures` 是启动期配置的就绪屏障，设置页与各服务均按 `requireValue` 直接读取配置项 provider。

新增或引入一个配置项 provider 时，必须同步把它加进 `preloadFutures`（归入 `//region settings` 段），否则：

* 设置页 `ref.watch(xxxProvider).requireValue` 会在配置未就绪时抛 `AsyncValueIsLoadingException`，表现为进入分区即报错。
* 服务或采集流程同样直接读 `requireValue`，首个使用方可能在配置加载完成前触发。

预热列表按顺序串行 await，不改为 `Future.wait()`：初始化存在前后依赖，顺序不保证会导致后续初始化失败。

# 5. 测试说明

执行测试遵循**最小必要原则**：

* 优先运行与修改范围相关的测试。
* 不随意执行耗时过长或影响较大的全量任务。
* 若无法执行测试，应明确说明原因。
* 若无法编写相关测试用例，例如无法注入测试环境应该明确说明原因等待开发者审查或调整代码结构。

测试底线：
* 一切测试必须以事实为准为事实服务。
* 不得跳过必要验证。
* 不得修改测试以掩盖真实缺陷。
* 不得为了通过测试而刻意在生产代码中写入测试相关白名单条件判定。
* 不得为了通过测试而刻意在生产代码中引入专为测试的代码。
* 不得为了减少麻烦而刻意忽略某些条件以降低测试覆盖。
* 除了必须由用户操作以观测现象的功能，原则上每个功能都必须有明确的测试覆盖。


# 6. 提交规范
新增文件后自动 `git add`
提交信息格式：新增/修复/优化 xxxxx
提交非平凡改动前，对本次新增行自检一遍：有无 4.4.8 的折行，与同文件现有方法有无 4.4.9 的复制或镜像。

# 7. 关键事件流

## 7.1 历史记录事件

**入口一：原始采集 → `HistoryRecorderNotifier.emitRaw`（`RawHistoryEvent`）**
* 剪贴板：`ClipboardNotifier.onClipboardChanged`（`core/services/clipboard/clipboard_service_provider.dart`）
* Android 通知：`AndroidNotificationListenerNotifier._onNotifyEvent`（`core/platform/android/android_notification_listener_provider.dart`）
* 短信：`AndroidChannelNotifier._onMethodCall` 的 `.onSmsChanged` 分支（`core/platform/channels/android/android_channel_method_call.dart`）
* 截图：`ScreenshotDetectNotifier._onScreenShotDetected`（`core/platform/android/screenshot_detect_provider.dart`）

**入口二：已有记录的增量变更 → `HistoryRecorderNotifier.emitDelta` / `HistoriesNotifier.addDelta`（`HistoryDeltaEvent`）**
* 同步落库：`HistoryRecorderNotifier._addData`、`HistorySyncNotifier._emitDelta`（`core/services/history/history_sync_provider.dart`）、`StorageNotifier.uploadSyncFailedData`（`core/services/transport/storage/storage_provider.dart`）
* 页面操作：`HistoryDeleteNotifier.delete`、`HistoryModifyNotifier._persistUpdate`、`HistoryListView.onTopMenuSelected`、`ClipboardSourceHead`、`DataCleanupNotifier`
* 仅本地记录：`FileTransferNotifier._recordSendHistory`、`FileReceiverNotifier._completeReceive`（后续改为 `HistoryRecorderNotifier.recordLocal`）

**汇合与推进**
`HistoryRecorderNotifier.emitRaw` → `_process` → `_addData` → `emitDelta` → `_deltaIn`
→ `HistoryRecorderNotifier._maintainLatest`（唯一出口，维护 `_latest`：`isAdd` 且 id 更大时推进，`isDelete` 命中 `_latest` 时调 `refreshLatest` 全库重查；`_latest` 同时供 `_process` 做同内容去重与图片 MD5 去重）
→ `HistoryRecorderNotifier.events`
    ├→ `HistoriesNotifier._listen` → `HistoriesNotifier.events` → `HistoryLocatorNotifier`、`SearchNotifier`、历史列表 UI
    └→ `SyncAutoCopy._onDeltaEvent`（`isAdd && fromSync`，以 `history.id >= _recorder.latest.id` 作为剪贴板只前进门）

## 7.2 同步与 ACK 事件

**入站生产者（解析为 `MessageSyncEvent` / `MessageAckSyncEvent`）**
* Socket 消息：`SessionNotifier.handleSocketMessage`（`core/services/transport/socket/session/session_provider.dart`）接收 `.sync / .missingData / .ackSync`，经 `SessionNotifier._onSyncMsg` / `_onMissingData`（`session_message_handler.dart`）
* 存储消息：`StorageNotifier._dispatchWsMessage`（`.change / .appInfo / .ack`）与 `StorageNotifier._syncMissingDataForDevices`（`core/services/transport/storage/storage_provider.dart`），经 `StorageNotifier._syncData`
* 统一解析与投递：`SyncReceiveDispatcher.handleSync` / `handleAckSync` → `MessageSyncNotifier.emitSync` / `emitAckSync`（`core/services/transport/message_sync/`）

**消费者（`MessageSyncNotifier.syncEvents`）**
* 历史：`HistorySyncNotifier._listenSyncEvents`
* 标签：`TagSyncNotifier._listenSyncEvents`
* 设备：`DeviceSyncNotifier._listenSyncEvents`
* 来源信息：`AppInfoSyncNotifier._listenSyncEvents`
* 规则：`RuleSyncNotifier._listenSyncEvents`
* 脚本模块：`ScriptModuleSyncNotifier._listenSyncEvents`
* 脚本：`ScriptSyncNotifier._listenSyncEvents`

**ACK 与游标推进**
* 各处理器完成 → `MessageSyncNotifier.completeSync`：直连/补数来源且成功时产出 `pendingAckEvents` → `AckSyncConsumer._sendPendingAcks` 发 `.ackSync`；存储来源由 `SyncReceiveDispatcher.handleSyncAndWait` / `MessageSyncNotifier.emitSyncAndWait` 等待唤醒，`applyStorageSyncWithCursor` 写消费游标，存储侧随后发 ACK 并推进补数进度
* 对端 ACK → `MessageSyncNotifier.ackSyncEvents` → `AckSyncConsumer._storeIncomingAcks`（写 `OperationSync` 游标）+ `HistorySyncNotifier._listenAckSyncEvents`（置 `History.sync`）
* 补数进度：`SessionNotifier._onMissingData` / `StorageNotifier._syncMissingDataForDevices` → `MessageSyncNotifier.emitMissingDataBatch` → `missingDataBatchEvents` → `MissingDataSyncProgress._onBatchEvent`

**出站**
各业务服务写 `OperationRecord` → `SyncPushNotifier.pushRecord` / `sendMissingData` → `MessageSenderNotifier.sendToAll` / `sendToDevice` → `SessionNotifier.sendData` 或 `StorageNotifier.storeData`（写 `history/{devId}/{date}/{opId}`）。
