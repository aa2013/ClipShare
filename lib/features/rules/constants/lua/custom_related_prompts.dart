
import 'package:clipshare/shared/models/re-editor/field_prompt.dart';
import 'package:clipshare/shared/models/re-editor/function_prompt.dart';
import 'package:re_editor/re_editor.dart';

const Map<String, List<CodePrompt>> luaCustomRelatedPrompts = {
  'log': [
    FunctionPrompt(
      word: 'info',
      returnType: 'void',
      parameters: {
        'log': 'string',
      },
      desc: .codePromptLogInfo,
    ),
    FunctionPrompt(
      word: 'debug',
      returnType: 'void',
      parameters: {
        'log': 'string',
      },
      desc: .codePromptLogDebug,
    ),
    FunctionPrompt(
      word: 'warn',
      returnType: 'void',
      parameters: {
        'log': 'string',
      },
      desc: .codePromptLogWarn,
    ),
    FunctionPrompt(
      word: 'error',
      returnType: 'void',
      parameters: {
        'log': 'string',
      },
      desc: .codePromptLogError,
    ),
  ],
  'json': [
    FunctionPrompt(
      word: 'encode',
      returnType: 'string',
      parameters: {
        'value': 'table',
      },
      desc: .codePromptJsonEncode,
    ),
    FunctionPrompt(
      word: 'decode',
      returnType: 'table',
      parameters: {
        'json': 'string',
      },
      desc: .codePromptJsonDecode,
    ),
  ],
  'ContentType': [
    FieldPrompt(
      word: 'sms',
      type: 'string',
      desc: .codePromptSmsType,
    ),
    FieldPrompt(
      word: 'text',
      type: 'string',
      desc: .codePromptTextType,
    ),
    FieldPrompt(
      word: 'image',
      type: 'string',
      desc: .codePromptImageType,
    ),
    FieldPrompt(
      word: 'notification',
      type: 'string',
      desc: .codePromptNotificationType,
    ),
  ],
  'params': [
    FieldPrompt(
      word: 'type',
      type: 'ContentType',
      desc: .codePromptParamsContentType,
    ),
    FieldPrompt(
      word: 'source',
      type: 'string?',
      desc: .codePromptParamsContentSource,
    ),
    FieldPrompt(
      word: 'sourceName',
      type: 'string?',
      desc: .codePromptParamsContentSourceName,
    ),
    FieldPrompt(
      word: 'title',
      type: 'string?',
      desc: .codePromptParamsContentNotificationTitle,
    ),
    FieldPrompt(
      word: 'content',
      type: 'string',
      desc: .codePromptParamsContentDetail,
    ),
    FieldPrompt(
      word: 'extractedContent',
      type: 'string?',
      desc: .codePromptParamsContentExtracted,
    ),
    FieldPrompt(
      word: 'tags',
      type: 'table?',
      desc: .codePromptParamsContentTags,
    ),
    FieldPrompt(
      word: 'isSyncDisabled',
      type: 'bool?',
      desc: .codePromptParamsContentIsSyncDisabled,
    ),
  ],
  'android': [
    FunctionPrompt(
      word: 'toast',
      desc: .codePromptAndroidToast,
      returnType: 'void',
      parameters: {'content': 'string'},
    ),
    FunctionPrompt(
      word: 'sendHistoryChangedBroadcast',
      desc: .codePromptAndroidSendHistoryChangedBroadcast,
      returnType: 'void',
      parameters: {
        'type': 'ContentType',
        'content': 'string',
        'from_dev_id': 'string',
        'from_dev_name': 'string',
      },
    ),
  ],
  'Platform': [
    FieldPrompt(
      word: 'isAndroid',
      type: 'bool',
      desc: .codePromptPlatformIsAndroid,
    ),
    FieldPrompt(
      word: 'isIOS',
      type: 'bool',
      desc: .codePromptPlatformIsIOS,
    ),
    FieldPrompt(
      word: 'isWindows',
      type: 'bool',
      desc: .codePromptPlatformIsWindows,
    ),
    FieldPrompt(
      word: 'isMacOS',
      type: 'bool',
      desc: .codePromptPlatformIsMacOS,
    ),
    FieldPrompt(
      word: 'isLinux',
      type: 'bool',
      desc: .codePromptPlatformIsLinux,
    ),
  ],
  'app': [
    FieldPrompt(
      word: 'versionName',
      type: 'string',
      desc: .codePromptAppVersionName,
    ),
    FieldPrompt(
      word: 'versionNumber',
      type: 'int',
      desc: .codePromptAppVersionNumber,
    ),
  ],
  'self': [
    FieldPrompt(
      word: 'devId',
      type: 'string',
      desc: .codePromptDeviceSelfId,
    ),
    FieldPrompt(
      word: 'devName',
      type: 'string',
      desc: .codePromptDeviceSelfName,
    ),
  ],
  'crypto': [
    FunctionPrompt(
      word: 'calcMD5',
      returnType: 'string',
      desc: .codePromptCryptoMD5,
      parameters: {
        'content':'string'
      },
    ),
    FunctionPrompt(
      word: 'calcSHA1',
      returnType: 'string',
      parameters: {
        'content':'string'
      },
      desc: .codePromptCryptoSHA1,
    ),
    FunctionPrompt(
      word: 'calcSHA256',
      returnType: 'string',
      parameters: {
        'content':'string'
      },
      desc: .codePromptCryptoSHA256,
    ),
  ],
  'base64': [
    FunctionPrompt(
      word: 'encode',
      returnType: 'string',
      desc: .codePromptBase64Encode,
      parameters: {
        'content':'string'
      },
    ),
    FunctionPrompt(
      word: 'decode',
      returnType: 'string',
      parameters: {
        'content':'string'
      },
      desc: .codePromptBase64Decode,
    ),
  ],
  'regex': [
    FunctionPrompt(
      word: 'match',
      returnType: 'table',
      desc: .codePromptRegexMatch,
      parameters: {
        'content': 'string',
        'pattern': 'string',
        'caseSensitive': 'bool',
        'multiLines': 'bool',
        'dotAll': 'bool',
      },
    ),
    FunctionPrompt(
      word: 'matchGroups',
      returnType: 'table',
      desc: .codePromptRegexMatchGroups,
      parameters: {
        'content': 'string',
        'pattern': 'string',
        'caseSensitive': 'bool',
        'multiLines': 'bool',
        'dotAll': 'bool',
      },
    ),
  ],
  'http':[
    FunctionPrompt(
      word: 'getAsync',
      returnType: 'table',
      desc: .codePromptHttpGet,
      parameters: {
        'url': 'string',
        'options': 'table',
      },
    ),
    FunctionPrompt(
      word: 'postAsync',
      returnType: 'table',
      desc: .codePromptHttpPost,
      parameters: {
        'url': 'string',
        'options': 'table',
        'body': 'table?',
      },
    ),
    FunctionPrompt(
      word: 'putAsync',
      returnType: 'table',
      desc: .codePromptPut,
      parameters: {
        'url': 'string',
        'options': 'table',
        'body': 'table?',
      },
    ),
    FunctionPrompt(
      word: 'deleteAsync',
      returnType: 'table',
      desc: .codePromptDelete,
      parameters: {
        'url': 'string',
        'options': 'table',
        'body': 'table?',
      },
    ),
  ],
  'task': [
    FunctionPrompt(
      word: 'create',
      returnType: 'task',
      desc: .codePromptTaskCreate,
      parameters: {
      },
    ),
  ]
};