import 'package:clipshare/shared/models/re-editor/field_prompt.dart';
import 'package:clipshare/shared/models/re-editor/function_prompt.dart';
import 'package:re_editor/re_editor.dart';

const List<CodePrompt> luaCustomDirectPrompts = [
  FunctionPrompt(
    word: 'print',
    returnType: 'void',
    parameters: {
      'log': 'string',
    },
    desc: .codePromptPrint,
  ),
  FieldPrompt(
    word: 'log',
    type: 'table',
    desc: .codePromptLog,
  ),
  FieldPrompt(
    word: 'json',
    type: 'table',
    desc: .codePromptJson,
  ),
  FieldPrompt(
    word: 'ContentType',
    type: 'table',
    desc: .codePromptContentType,
  ),
  FieldPrompt(
    word: 'params',
    type: 'table',
    desc: .codePromptScriptParams,
  ),
  FieldPrompt(
    word: 'android',
    type: 'table',
    desc: .codePromptPlatformAndroid,
  ),
  FunctionPrompt(
    word: 'notify',
    desc: .codePromptNotify,
    returnType: 'void',
    parameters: {
      'title': 'string',
      'content': 'string',
    },
  ),
  FieldPrompt(
    word: 'Platform',
    type: 'table',
    desc: .codePromptPlatform,
  ),
  FieldPrompt(
    word: 'app',
    type: 'table',
    desc: .codePromptApp,
  ),
  FieldPrompt(
    word: 'self',
    type: 'table',
    desc: .codePromptDeviceSelf,
  ),
  FieldPrompt(
    word: 'crypto',
    type: 'table',
    desc: .codePromptCrypto,
  ),
  FieldPrompt(
    word: 'base64',
    type: 'table',
    desc: .codePromptBase64,
  ),
  FieldPrompt(
    word: 'regex',
    type: 'table',
    desc: .codePromptRegex,
  ),
  FieldPrompt(
    word: 'http',
    type: 'table',
    desc: .codePromptHttp,
  ),
  FieldPrompt(
    word: 'task',
    type: 'table',
    desc: .codePromptTask,
  ),
  FunctionPrompt(
    word: 'async',
    returnType: 'async func',
    desc: .codePromptAsync,
    parameters: {
      'func': 'Function'
    },
  ),
  FunctionPrompt(
    word: 'await',
    returnType: 'any',
    desc: .codePromptAwait,
    parameters: {
      'asyncFunc': 'async func'
    },
  ),
];