<p align="center">
  <span>简体中文</span> |
  <a href="./README_EN.md">English</a>
</p>

# ClipShare

ClipShare 是一个基于 Flutter 的跨平台剪贴板同步工具，支持文本、图片、文件、短信等内容在多设备间同步。

- 官网：[https://clipshare.coclyun.top](https://clipshare.coclyun.top)
- 相关仓库
  + 中转程序：[ForwardServer](https://github.com/aa2013/ClipShareForwardServer)
  + UI 组件库：[clipshare_ui](https://github.com/aa2013/clipshare_ui)
  + 剪贴板监听插件：[ClipboardListener](https://github.com/aa2013/ClipboardListener)

## 项目起源

该项目源于我想找一个 Android 平台上的剪贴板同步工具，但是基本上在 Andorid10+ 系统上都无法后台无感同步和公网环境下同步（本人是个懒人）于是决定自己来实现。

iOS 版本虽已加入构建，但是还未经过充分测试

## 技术栈

- Flutter + Dart
- 状态管理：Riverpod 3
- 路由：go_router
- 数据库：drift
- 平台原生能力：Android / Windows / Linux / macOS
- 自定义 analyzer 插件强制分层依赖方向

## 核心能力

- 多设备剪贴板同步（文本、图片、文件、短信）
- 局域网设备发现与直连同步
- 公网中转同步（Forward Server）
- WebDAV / S3 对象存储中转
- 历史记录管理（搜索、筛选、标签、统计、导出 Excel）
- 文件拖拽发送与同步进度跟踪
- 安全能力：应用密码、重新验证、加密密钥配置等
- 规则管理：正则匹配与 Lua 自定义脚本

## 同步方案

ClipShare 当前支持三类同步方案：

+ 内网：
  + 同网段设备自动发现后通过 Socket 通信同步。
+ 公网：
  + 中转服务：通过中转服务做数据转发。
  + WebDAV / S3 做存储中转，配合通知服务触发变更通知。

> 注意：WebDAV/S3 存储中转 当前仍然为实验性功能

中转程序项目仓库：[ForwardServer](https://github.com/aa2013/ClipShareForwardServer)

## Android 剪贴板监听说明

Android 侧目前主要有两类监听路径：

1. 系统日志方式：大多数系统可用，但在部分 ROM（如部分 OriginOS ）可能拿不到可用日志。
2. 系统隐藏 API 方式：通过 shell/root 进程反射调用隐藏 API，兼容性更广，但在深度魔改系统上仍可能受限。

## 支持平台

| 平台 | 状态 | 说明             |
| --- | --- |----------------|
| Android | ✅ | 已支持            |
| Windows | ✅ | 已支持            |
| Linux | ✅ | 已支持            |
| macOS | ✅ | 已支持            |
| iOS | ✅ | 已支持，但未经过充分测试 |

## 项目结构

### 顶层目录

```text
assets/      # 静态资源（图片、内置 markdown、脚本等）
docs/        # 文档资源
go/          # Go 服务（通知服务）
lib/         # Flutter 主体代码
tools/       # 本地工具（自定义 analyzer 插件、代码生成脚本）
scripts/     # 本地构建与打包脚本
android/     # Android 项目原生工程，通常仅当需要编写原生代码混合开发时才会修改
windows/     # Windows 项目原生工程，通常仅当需要编写原生代码混合开发时才会修改
macos/       # Macos 项目原生工程，通常仅当需要编写原生代码混合开发时才会修改
linux/       # Linux 项目原生工程，通常仅当需要编写原生代码混合开发时才会修改
ios/         # iOS 项目原生工程，通常仅当需要编写原生代码混合开发时才会修改
```

### Flutter 分层结构（`lib/`）

代码按依赖方向严格单向分层（A → B 表示 A 依赖 B，由自定义 analyzer 插件 `dependency_direction` lint 强制）：

```text
lib/
  features/    # 功能域层：页面、providers、组件、领域模型（依赖 core 与 shared）
  core/        # 核心层：全局服务、数据库、配置、调度器（仅依赖 shared）
  shared/      # 共享层：通用常量、模型、枚举、工具、组件（不依赖任何上层）
  routing/     # go_router 路由定义
  scripts/     # 内置脚本（Lua 模板）
  l10n/        # 国际化
  theme/       # 主题
  main.dart    # 应用入口
```

### `core/` 目录说明

```text
core/
  constants/   # 全局常量
  database/    # drift 数据库（tables/、dao/、views/）
  services/    # 运行期核心服务，按领域分子目录
  settings/    # 配置项 provider，按配置域分子目录
  scheduler/   # 定时任务编排
  startup/     # 启动流程
  platform/    # 平台通道与原生交互
  runtime/     # 运行期状态
  extensions/  # 通用扩展
```

### `features/` 功能域

每个功能域目录内部按 `pages/`、`providers/`、`widgets/`、`models/`、`enums/`、`utils/`、`constants/` 等子目录组织：

| 功能域 | 作用 |
| --- | --- |
| `home` | 主页面入口与导航（大屏/小屏布局） |
| `history` | 历史记录展示、搜索、筛选与操作 |
| `device` | 设备发现、配对、连接管理 |
| `settings` | 应用配置页面（宽屏导航壳 + 二级页） |
| `file_transfer` | 文件传输相关页面 |
| `rules` | 规则管理与 Lua 脚本 |
| `tags` | 标签管理 |
| `auth` | 应用鉴权与密码保护 |
| `data_cleanup` | 数据清理 |
| `app_selection` | 应用选择（来源/规则目标） |
| `app_update` | 应用更新 |
| `logs` | 日志查看与问题排查 |
| `qr_scanner` | 二维码扫描页 |
| `guide` | 首次使用引导 |
| `working_mode_selection` | Android 工作模式选择（如 Shizuku/Root/忽略） |
| `segment_words` | 分词页 |
| `popup_window` | 快捷键唤起的独立弹窗窗口（历史、文件发送等） |
| `splash` | 启动页 |
| `db_editor` | 数据库调试与 SQL 执行 |
| `update_log` | 更新日志展示 |
| `licenses` | 许可证页面 |
| `debug` | 调试页：仅 debug 构建可见，手动验证组件与弹窗 |

### `tools/` 目录说明

- `tools/clipshare_dependency_lint/`：自定义 analyzer 插件，通过 `dependency_direction` 规则以 ERROR 级强制 features → core → shared 分层依赖方向。
- `tools/scripts/`：代码生成脚本（Lua 模板生成等）。

## 国际化（i18n）说明

项目 i18n 基于 Flutter gen-l10n：

- 翻译文案位于 `lib/l10n/arb/`，文案以 `app_zh.arb` 为源头，`app_en.arb` 为英文翻译；gen-l10n 的技术模板为 `app_en.arb`。
- `@key` 元数据按语言分文件维护：`app_zh.arb` 的 `@key.description` 写中文描述，`app_en.arb` 写英文描述，禁止中英文合并写在同一个 `description` 中；每个词条在各语言 ARB 中都必须有 `description`，内容说明词条在当前代码中的用途与展示位置，并随代码同步更新。`placeholders` 属于结构元数据，只维护在模板 `app_en.arb` 中。
- 生成类输出到 `lib/l10n/gen/`，业务代码统一从 `lib/l10n/l10n.dart` 导入后使用 `l10n.xxx`。
- 无 context 的调用点使用全局 `l10n`；语言配置加载与切换时由 `appLocalizationsProvider` 重新赋值。

新增语言建议按以下步骤：

1. 在 `lib/l10n/arb/` 新增对应语言的 ARB 文件，键集合与 `app_en.arb` 对齐，并为每个词条补充该语言的 `@key.description`（`placeholders` 只维护在 `app_en.arb`）。
2. 在 `lib/l10n/app_language.dart` 的 `AppLanguage` 增加枚举值、存储值与 Locale，并加入 `supportedValues`。
3. 按需在 `l10n.yaml` 的 `preferred-supported-locales` 中登记该语言。
4. 执行 `flutter gen-l10n` 重新生成 `lib/l10n/gen/`。

这样可以保证所有语言的键空间一致，便于做缺失检查和维护。

## 数据库

本项目基于 `sqlite`，使用 [drift](https://pub.dev/packages/drift) 框架，代码位于 `lib/core/database/`：

- `tables/`：表实体定义
- `dao/`：数据访问对象
- `views/`：drift 视图（`.drift` 文件）
- 生成产物（`.g.dart`）由 build_runner 维护，提交到 Git

代码生成步骤：

1. 新增/修改 `lib/core/database/` 下的表、DAO 或视图定义。
2. 修改版本号：在 `lib/core/database/app_database.dart` 中递增数据库 schema 版本，并在迁移逻辑中补充对应迁移，注意 DDL 要兼容降级再升级的情况，如增加 `IF NOT EXISTS` 语法或判断字段存在性。
3. 执行 build_runner 生成/更新对应的 `.g.dart` 文件（建议使用 `--build-filter` 仅生成目标文件，避免无关产物被误删或误改）：

```bash
dart run build_runner build --delete-conflicting-outputs --build-filter="lib/core/database/**"
```

## Lua 脚本模板

规则系统的自定义脚本基于 Lua，内置模板源码位于 `lib/scripts/lua/`：

- 编辑 [lib/scripts/lua/src](lib/scripts/lua/src/) 子目录的 `.lua` 文件；`lib/scripts/lua/` 根目录的 `.dart` 文件由生成器维护，供业务代码同步读取。
- 所有 Lua 源码和编辑器声明都位于 `src/`，不与 Dart 产物平铺。

生成命令：

```sh
dart run tools/scripts/generate_lua_templates.dart
dart run tools/scripts/generate_lua_templates.dart --check
```

生成器不依赖第三方包，会自动扫描 `lib/scripts/*/src`，供后续扩展其他脚本语言。产物提交到 Git，构建应用无需额外读取 Lua assets。修改源文件后须运行生成命令；`--check` 和生成器测试会检测未同步的产物。

### 生成指令

需要生成产物的 `.lua` 源文件顶部声明输出路径与常量名：

```lua
-- @output script_template.dart
-- @const scriptTemplateLua
```

源文件内可使用的全部指令（均为 Lua 注释形态，生成器在生成时剔除指令行）：

源文件内可使用的指令（均为 Lua 注释形态，生成器在生成时剔除指令行）：

| 指令 | 作用 |
| --- | --- |
| `-- @output <文件名>` | 声明产物 Dart 文件路径，相对所在语言目录 |
| `-- @const <常量名>` | 声明生成的 Dart 常量名，全局唯一 |
| `-- @include <常量名>` | 在原位置展开另一源文件的内容，如 `-- @include luaSandboxEnv` |
| `__TPL_<名称>__` | 占位符，生成时还原为 `{{<名称>}}`，运行时由 Lua 侧处理 |

规则：

- `@output` 与 `@const` 必须成对出现；`@const` 重复会报错。
- `@include` 支持嵌套，循环包含会报错；不要在普通注释或字符串中使用这些指令文本。
- 同一目标文件可以由多个源文件贡献多个常量；不带任何指令的 `.lua` 不参与生成，仅作编辑器声明或辅助文件。
- 生成的 Dart 产物为 raw 三引号多行字符串（`//language=lua` 注入标记供 IDE 高亮），因此 Lua 源码中不能出现 `'''`。

### 模板约定

- 动态参数在运行时传入 Lua（字符串经 base64 编码），不在 Dart 侧替换模板占位符。
- 包含片段里的 `scope`、`log` 由外层函数声明局部变量 `isTest`、`funcName` 后展开。编辑器不会执行包含指令，类型声明仅用于辅助分析。

### 编辑器支持

使用支持 Lua 的插件打开 `.lua` 源文件可获得语法高亮和检查；LuaLS / EmmyLua 可读取 `editor_types.lua` 中的声明。声明文件不参与生成或运行。跨文件包含关系不会被 Lua 语言服务器自动展开，因此补全不等于运行时验证。

完整运行验证仍需要应用的 Lua 运行环境。

规则脚本开发详见 `docs/rules_lua_script_guide.md`。

## 开发环境要求

- Flutter `3.50.3`
- Dart SDK `>=3.14.0 <4.0.0`
- Android 构建需要 JDK 17
- Linux 桌面构建需安装 GTK 等依赖

## 本地运行

```bash
flutter pub get
flutter run
```

## 脚本

项目提供了相关脚本（位于 `scripts/`）：

### 构建与打包

> Windows, Linux, macOS 需要使用 [Fastforge](https://fastforge.dev/getting-started)

- Android APK：`scripts/build_apk.bat`
- Windows Release（便携版）：`scripts/build_windows.bat`
- Windows EXE 打包（Fastforge）：`scripts/build_windows_exe.bat`
- Linux 打包（Fastforge, deb/appimage/rpm）：`scripts/build_linux.sh pack`
- macOS DMG 打包 (Fastforge)：`scripts/build_macos.sh`
- iOS 打包 (未签名)：`scripts/build_ios_nosign.sh`

GitHub Actions 也提供了对应平台流水线，见 `.github/workflows/`：

- `build-all.yml`
- `build-android.yml`
- `build-windows.yml`
- `build-linux.yml`
- `build-macos.yml`
- `build-ios-nosign.yml`
- `build-notify-docker-image.yml`

### 代码生成

- 应用图标生成：`scripts/icon_gen.bat`
- Lua 模板生成：`dart run tools/scripts/generate_lua_templates.dart`

### 依赖方向检查

- 自定义 analyzer 插件随 IDE / `dart analyze` 自动生效；离线批量检查可执行 `scripts/check_dependency_direction.dart`。

## 可选：自建通知服务（对象存储中转配套）

仓库内提供 Go 实现的通知服务：`go/notification`。

- 默认监听端口：`8083`
- Docker Compose 示例：`go/notification/docker-compose.yml`

启动（本地 Go）：

```bash
cd go/notification
go run . -port 8083
```

## 许可证

本项目使用 [GPL-3.0](./LICENSE) 许可证。
