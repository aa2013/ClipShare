# 内置 Lua 模板

编辑 [src](src/) 子目录的 `.lua` 文件；当前目录的 `.dart` 文件由生成器维护，供业务代码同步读取。所有 Lua 源码和编辑器声明都位于 `src/`，不与 Dart 产物平铺。

```sh
dart run tools/scripts/generate_lua_templates.dart
dart run tools/scripts/generate_lua_templates.dart --check
```

生成器不依赖第三方包，会自动扫描 `lib/scripts/*/src`，供后续扩展其他脚本语言。产物提交到 Git，构建应用无需额外读取 Lua assets。修改源文件后须运行生成命令；`--check` 和生成器测试会检测未同步的产物。

## 生成声明

- 需要生成产物的 `.lua` 源文件顶部声明输出路径与常量名：

```lua
-- @output script_template.dart
-- @const scriptTemplateLua
```

- `@output` 的路径相对当前语言目录（如 `lib/scripts/lua`），`@const` 为生成的 Dart 常量名。
- 同一目标文件可以由多个源文件贡献多个常量；没有 `@output` / `@const` 声明的 `.lua` 不参与生成，仅作编辑器声明或辅助文件。

## 模板约定

- `-- @include luaSandboxEnv` 和 `-- @include luaCustomModules` 在原位置展开公共片段；不要在普通注释或字符串中使用这些指令文本。
- 动态参数在运行时传入 Lua（字符串经 base64 编码），不再在 Dart 侧替换模板占位符。
- 包含片段里的 `scope`、`log` 由外层函数声明局部变量 `isTest`、`funcName` 后展开。编辑器不会执行包含指令，类型声明仅用于辅助分析。

## 编辑器支持

使用支持 Lua 的插件打开 `.lua` 源文件可获得语法高亮和检查；LuaLS / EmmyLua 可读取 `editor_types.lua` 中的声明。声明文件不参与生成或运行。跨文件包含关系不会被 Lua 语言服务器自动展开，因此补全不等于运行时验证。

完整运行验证仍需要应用的 Lua 运行环境。
