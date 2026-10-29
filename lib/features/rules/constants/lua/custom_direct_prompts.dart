import 'package:clipshare/shared/enums/code_prompt_description.dart';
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
    desc: CodePromptDescription.codePromptPrint,
  ),
  FieldPrompt(
    word: 'log',
    type: 'table',
    desc: CodePromptDescription.codePromptLog,
  ),
  FieldPrompt(
    word: 'json',
    type: 'table',
    desc: CodePromptDescription.codePromptJson,
  ),
  FieldPrompt(
    word: 'ContentType',
    type: 'table',
    desc: CodePromptDescription.codePromptContentType,
  ),
  FieldPrompt(
    word: 'params',
    type: 'table',
    desc: CodePromptDescription.codePromptScriptParams,
  ),
  FieldPrompt(
    word: 'android',
    type: 'table',
    desc: CodePromptDescription.codePromptPlatformAndroid,
  ),
  FunctionPrompt(
    word: 'notify',
    desc: CodePromptDescription.codePromptNotify,
    returnType: 'void',
    parameters: {
      'title': 'string',
      'content': 'string',
    },
  ),
  FieldPrompt(
    word: 'Platform',
    type: 'table',
    desc: CodePromptDescription.codePromptPlatform,
  ),
  FieldPrompt(
    word: 'app',
    type: 'table',
    desc: CodePromptDescription.codePromptApp,
  ),
  FieldPrompt(
    word: 'self',
    type: 'table',
    desc: CodePromptDescription.codePromptDeviceSelf,
  ),
  FieldPrompt(
    word: 'crypto',
    type: 'table',
    desc: CodePromptDescription.codePromptCrypto,
  ),
  FieldPrompt(
    word: 'base64',
    type: 'table',
    desc: CodePromptDescription.codePromptBase64,
  ),
  FieldPrompt(
    word: 'regex',
    type: 'table',
    desc: CodePromptDescription.codePromptRegex,
  ),
  FieldPrompt(
    word: 'http',
    type: 'table',
    desc: CodePromptDescription.codePromptHttp,
  ),
  FieldPrompt(
    word: 'task',
    type: 'table',
    desc: CodePromptDescription.codePromptTask,
  ),
  FunctionPrompt(
    word: 'async',
    returnType: 'async func',
    desc: CodePromptDescription.codePromptAsync,
    parameters: {
      'func': 'Function'
    },
  ),
  FunctionPrompt(
    word: 'await',
    returnType: 'any',
    desc: CodePromptDescription.codePromptAwait,
    parameters: {
      'asyncFunc': 'async func'
    },
  ),
];