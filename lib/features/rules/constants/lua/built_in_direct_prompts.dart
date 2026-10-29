import 'package:clipshare/shared/enums/code_prompt_description.dart';
import 'package:clipshare/shared/models/re-editor/field_prompt.dart';
import 'package:clipshare/shared/models/re-editor/function_prompt.dart';
import 'package:clipshare/shared/models/re-editor/snippet_prompt.dart';
import 'package:re_editor/re_editor.dart';

//lua原生补全提示
const List<CodePrompt> luaBuiltinDirectPrompts = [
  SnippetPrompt(
    word: 'if',
    snippet: 'if \$condition then\n\t\nend',
    desc: CodePromptDescription.codePromptIfSnippet,
  ),
  SnippetPrompt(
    word: 'else',
    snippet: 'else \n\t\nend',
    desc: CodePromptDescription.codePromptElseSnippet,
  ),
  SnippetPrompt(
    word: 'elseif',
    snippet: 'elseif \n\t\nend',
    desc: CodePromptDescription.codePromptElseIfSnippet,
  ),
  SnippetPrompt(
    word: 'while',
    snippet: 'while \$condition do\n\nend',
    desc: CodePromptDescription.codePromptWhileSnippet,
  ),
  SnippetPrompt(
    word: 'repeat',
    snippet: 'repeat\n\nuntil \$condition',
    desc: CodePromptDescription.codePromptRepeatSnippet,
  ),

  // for 数值循环
  SnippetPrompt(
    word: 'for',
    snippet: 'for i = 1, \$n do\n\t\nend',
    desc: CodePromptDescription.codePromptForSnippet,
  ),

  // for 带步长
  SnippetPrompt(
    word: 'forstep',
    snippet: 'for i = 1, \$n, \$step do\n\t\nend',
    desc: CodePromptDescription.codePromptForStepSnippet,
  ),

  // ipairs 遍历数组
  SnippetPrompt(
    word: 'ipairs',
    snippet: 'for i, v in ipairs(\$list) do\n\t\nend',
    desc: CodePromptDescription.codePromptIPairsSnippet,
  ),

  // pairs 遍历 table
  SnippetPrompt(
    word: 'pairs',
    snippet: 'for k, v in pairs(\$t) do\n\t\nend',
    desc: CodePromptDescription.codePromptPairsSnippet,
  ),

  // function 定义
  SnippetPrompt(
    word: 'func',
    snippet: 'function func()\n\t\nend',
    desc: CodePromptDescription.codePromptFunctionSnippet,
  ),

  // local function
  SnippetPrompt(
    word: 'lfunc',
    snippet: 'local function func()\n\t\nend',
    desc: CodePromptDescription.codePromptLocalFunctionSnippet,
  ),

  FieldPrompt(
    word: 'math',
    type: 'table',
    desc: CodePromptDescription.codePromptMath,
  ),
  FieldPrompt(
    word: 'string',
    type: 'table',
    desc: CodePromptDescription.codePromptString,
  ),
  FieldPrompt(
    word: 'table',
    type: 'table',
    desc: CodePromptDescription.codePromptTable,
  ),
  FieldPrompt(
    word: 'utf8',
    type: 'table',
    desc: CodePromptDescription.codePromptUtf8,
  ),
  FieldPrompt(
    word: 'os',
    type: 'table',
    desc: CodePromptDescription.codePromptOs,
  ),
  FunctionPrompt(
    word: 'type',
    returnType: 'string',
    parameters: {'v': 'any'},
    desc: CodePromptDescription.codePromptType,
  ),
  FunctionPrompt(
    word: 'tostring',
    returnType: 'string',
    parameters: {'v': 'any'},
    desc: CodePromptDescription.codePromptToString,
  ),
  FunctionPrompt(
    word: 'tonumber',
    returnType: 'number?',
    parameters: {'v': 'any'},
    desc: CodePromptDescription.codePromptToNumber,
  ),
  FunctionPrompt(
    word: 'pairs',
    returnType: 'iterator',
    parameters: {'t': 'table'},
    desc: CodePromptDescription.codePromptPairs,
  ),
  FunctionPrompt(
    word: 'ipairs',
    returnType: 'iterator',
    parameters: {'t': 'table'},
    desc: CodePromptDescription.codePromptIpairs,
  ),
  FunctionPrompt(
    word: 'next',
    returnType: 'any',
    parameters: {'t': 'table', 'index': 'any?'},
    desc: CodePromptDescription.codePromptNext,
  ),
  FunctionPrompt(
    word: 'pcall',
    returnType: 'bool',
    parameters: {'f': 'function'},
    desc: CodePromptDescription.codePromptPcall,
  ),
  FunctionPrompt(
    word: 'xpcall',
    returnType: 'bool',
    parameters: {'f': 'function', 'err': 'function'},
    desc: CodePromptDescription.codePromptXpcall,
  ),
  FunctionPrompt(
    word: 'select',
    returnType: 'any',
    parameters: {'index': 'number'},
    desc: CodePromptDescription.codePromptSelect,
  ),
  FunctionPrompt(
    word: 'assert',
    returnType: 'any',
    parameters: {'v': 'any'},
    desc: CodePromptDescription.codePromptAssert,
  ),
  FunctionPrompt(
    word: 'error',
    returnType: 'void',
    parameters: {'msg': 'string'},
    desc: CodePromptDescription.codePromptError,
  ),
  FieldPrompt(
    word: '_VERSION',
    type: 'string',
    desc: CodePromptDescription.codePromptLuaVersion,
  ),
];