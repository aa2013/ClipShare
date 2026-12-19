import 'dart:io';

/// 脚本语言目录：每个子目录通过 src/ 下的源文件在同一目录生成 Dart 产物。
const scriptsDirectory = 'lib/scripts';
const sourceDirName = 'src';

/// 源文件内声明生成路径：相对所在语言目录的 Dart 文件路径。
const outputDirectivePattern = r'^--\s*@output\s+(\S+)\s*$';

/// 源文件内声明产物常量名。
const constDirectivePattern = r'^--\s*@const\s+([A-Za-z_][A-Za-z0-9_]*)\s*$';

/// 从项目根目录生成模板；--check 仅检查产物是否与源文件一致。
void main(List<String> args) {
  if (args.any((arg) => arg != '--check')) {
    stderr.writeln('Usage: dart run tools/scripts/generate_lua_templates.dart [--check]');
    exitCode = 64;
    return;
  }
  final root = findProjectRoot();
  final outputs = generateScriptTemplates(root);
  var stale = false;
  for (final entry in outputs.entries) {
    final file = File('${root.path}/${entry.key}');
    final matches = file.existsSync() &&
        file.readAsStringSync().replaceAll('\r\n', '\n') == entry.value;
    if (matches) {
      continue;
    }
    if (args.contains('--check')) {
      stderr.writeln('Outdated script template: ${entry.key}');
      stale = true;
    } else {
      file.writeAsStringSync(entry.value);
      stdout.writeln('Generated ${entry.key}');
    }
  }
  if (stale) {
    exitCode = 1;
  }
}

/// 从脚本所在目录向上查找 pubspec.yaml，定位项目根目录。
Directory findProjectRoot() {
  var directory = File.fromUri(Platform.script).parent;
  while (true) {
    if (File('${directory.path}/pubspec.yaml').existsSync()) {
      return directory;
    }
    final parent = directory.parent;
    if (parent.path == directory.path) {
      return Directory.current;
    }
    directory = parent;
  }
}

/// 扫描 lib/scripts 下所有语言目录的 src/*.lua，按源文件内指令生成 Dart 产物。
Map<String, String> generateScriptTemplates(Directory projectRoot) {
  final scriptsRoot = Directory('${projectRoot.path}/$scriptsDirectory');
  if (!scriptsRoot.existsSync()) {
    return const {};
  }
  final sourceFiles = <File>[];
  for (final languageDir in scriptsRoot.listSync().whereType<Directory>()) {
    final sourceDir = Directory('${languageDir.path}/$sourceDirName');
    if (!sourceDir.existsSync()) {
      continue;
    }
    final files = sourceDir.listSync(recursive: true).whereType<File>();
    sourceFiles.addAll(files.where((file) => file.path.endsWith('.lua')));
  }
  sourceFiles.sort((a, b) => a.path.compareTo(b.path));

  final sources = <String, String>{};
  final outputs = <String, List<({String constName, String sourceName})>>{};
  for (final file in sourceFiles) {
    final content = file.readAsStringSync().replaceAll('\r\n', '\n');
    final outputMatch = RegExp(outputDirectivePattern, multiLine: true).firstMatch(content);
    final constMatch = RegExp(constDirectivePattern, multiLine: true).firstMatch(content);
    if (outputMatch == null && constMatch == null) {
      continue;
    }
    if (outputMatch == null || constMatch == null) {
      throw StateError('${file.path} 缺少 -- @output 或 -- @const 声明');
    }
    final constName = constMatch.group(1)!;
    if (sources.containsKey(constName)) {
      throw StateError('重复的脚本模板常量：$constName（${file.path}）');
    }
    final targetPath = _resolveOutputPath(projectRoot, file, outputMatch.group(1)!);
    sources[constName] = _stripDirectives(content);
    outputs.putIfAbsent(targetPath, () => []).add(
      (constName: constName, sourceName: file.uri.pathSegments.last),
    );
  }

  final result = <String, String>{};
  for (final entry in outputs.entries) {
    final group = entry.value..sort((a, b) => a.sourceName.compareTo(b.sourceName));
    result[entry.key] = _buildDartFile(group, sources);
  }
  return result;
}

/// 解析源文件声明的输出路径，解析结果限制在仓库根目录内。
String _resolveOutputPath(Directory projectRoot, File sourceFile, String relativePath) {
  final languageDir = sourceFile.parent.parent;
  final target = File('${languageDir.path}/$relativePath');
  final rootPath = projectRoot.absolute.path.replaceAll('\\', '/');
  final targetPath = target.absolute.path.replaceAll('\\', '/');
  final prefix = rootPath.endsWith('/') ? rootPath : '$rootPath/';
  if (!targetPath.startsWith(prefix)) {
    throw StateError('生成路径超出项目目录：$relativePath（${sourceFile.path}）');
  }
  return targetPath.substring(prefix.length);
}

/// 去掉源文件中的生成指令行与指令后空行，避免把声明或多余空行写进生成的 Lua 字符串。
String _stripDirectives(String content) {
  final outputPattern = RegExp(outputDirectivePattern);
  final constPattern = RegExp(constDirectivePattern);
  final lines = content
      .split('\n')
      .where((line) => !outputPattern.hasMatch(line) && !constPattern.hasMatch(line))
      .toList();
  while (lines.isNotEmpty && lines.first.trim().isEmpty) {
    lines.removeAt(0);
  }
  return lines.join('\n');
}

/// 将同一目标文件的模板常量拼成 Dart 产物。
String _buildDartFile(
  List<({String constName, String sourceName})> group,
  Map<String, String> sources,
) {
  final buffer = StringBuffer()
    ..writeln('// GENERATED CODE - DO NOT MODIFY BY HAND.')
    ..writeln('// 修改 lib/scripts 内源文件后运行 dart run tools/scripts/generate_lua_templates.dart。')
    ..writeln();
  for (final item in group) {
    final source = expandTemplate(item.constName, sources);
    // [language=lua] 是 IDE 语言注入标记，编辑器据此对多行字符串按 Lua 语法高亮。
    buffer
      ..writeln('/// 内置 Lua 模板，来源：${item.sourceName}。')
      ..writeln('//language=lua')
      ..writeln('const String ${item.constName} = ${encodeLuaSource(source)};')
      ..writeln();
  }
  return buffer.toString();
}

/// 将 Lua 源码整体编码为 raw 三引号多行字符串，Lua 内容顶到行首保持原行结构。
/// raw 形态使源码中的反斜杠与美元符原样保留，无需逐字符转义；
/// 多行字符串紧跟开头的单个换行不计入字面量值，由它把内容行推回行首实现逐字节一致。
String encodeLuaSource(String source) {
  if (source.isEmpty) {
    return "''";
  }
  // 三引号序列会提前终止多行字符串，且 raw 形态无法转义，出现即无法安全编码。
  if (source.contains("'''")) {
    throw StateError("Lua source contains ''' and cannot be encoded as a raw multiline string");
  }
  return "r'''\n$source'''";
}

/// 展开注释包含点并还原运行时参数；引用链用于拒绝循环包含。
String expandTemplate(String name, Map<String, String> sources, [List<String> chain = const []]) {
  if (chain.contains(name)) {
    throw StateError('Circular Lua include: ${[...chain, name].join(' -> ')}');
  }
  final source = sources[name];
  if (source == null) {
    throw StateError('Unknown Lua include: $name');
  }
  final expanded = source.replaceAllMapped(
    RegExp(r'-- @include ([A-Za-z][A-Za-z0-9_]*)'),
    (match) => expandTemplate(match.group(1)!, sources, [...chain, name]),
  );
  return expanded.replaceAllMapped(
    RegExp(r'\b__TPL_([A-Za-z][A-Za-z0-9_]*)__\b'),
    (match) => '{{${match.group(1)}}}',
  );
}
