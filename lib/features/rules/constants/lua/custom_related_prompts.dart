
import 'package:clipshare/shared/enums/code_prompt_description.dart';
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
      desc: CodePromptDescription.codePromptLogInfo,
    ),
    FunctionPrompt(
      word: 'debug',
      returnType: 'void',
      parameters: {
        'log': 'string',
      },
      desc: CodePromptDescription.codePromptLogDebug,
    ),
    FunctionPrompt(
      word: 'warn',
      returnType: 'void',
      parameters: {
        'log': 'string',
      },
      desc: CodePromptDescription.codePromptLogWarn,
    ),
    FunctionPrompt(
      word: 'error',
      returnType: 'void',
      parameters: {
        'log': 'string',
      },
      desc: CodePromptDescription.codePromptLogError,
    ),
  ],
  'json': [
    FunctionPrompt(
      word: 'encode',
      returnType: 'string',
      parameters: {
        'value': 'table',
      },
      desc: CodePromptDescription.codePromptJsonDecode,
    ),
    FunctionPrompt(
      word: 'decode',
      returnType: 'table',
      parameters: {
        'json': 'string',
      },
      desc: CodePromptDescription.codePromptJsonDecode,
    ),
  ],
  'ContentType': [
    FieldPrompt(
      word: 'sms',
      type: 'string',
      desc: CodePromptDescription.codePromptSmsType,
    ),
    FieldPrompt(
      word: 'text',
      type: 'string',
      desc: CodePromptDescription.codePromptTextType,
    ),
    FieldPrompt(
      word: 'image',
      type: 'string',
      desc: CodePromptDescription.codePromptImageType,
    ),
    FieldPrompt(
      word: 'notification',
      type: 'string',
      desc: CodePromptDescription.codePromptNotificationType,
    ),
  ],
  'params': [
    FieldPrompt(
      word: 'type',
      type: 'ContentType',
      desc: CodePromptDescription.codePromptParamsContentType,
    ),
    FieldPrompt(
      word: 'source',
      type: 'string?',
      desc: CodePromptDescription.codePromptParamsContentSource,
    ),
    FieldPrompt(
      word: 'title',
      type: 'string?',
      desc: CodePromptDescription.codePromptParamsContentNotificationTitle,
    ),
    FieldPrompt(
      word: 'content',
      type: 'string',
      desc: CodePromptDescription.codePromptParamsContentDetail,
    ),
    FieldPrompt(
      word: 'extractedContent',
      type: 'string?',
      desc: CodePromptDescription.codePromptParamsContentExtracted,
    ),
    FieldPrompt(
      word: 'tags',
      type: 'table?',
      desc: CodePromptDescription.codePromptParamsContentTags,
    ),
    FieldPrompt(
      word: 'isSyncDisabled',
      type: 'bool?',
      desc: CodePromptDescription.codePromptParamsContentIsSyncDisabled,
    ),
  ],
  'android': [
    FunctionPrompt(
      word: 'toast',
      desc: CodePromptDescription.codePromptAndroidToast,
      returnType: 'void',
      parameters: {'content': 'string'},
    ),
    FunctionPrompt(
      word: 'sendHistoryChangedBroadcast',
      desc: CodePromptDescription.codePromptAndroidSendHistoryChangedBroadcast,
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
      desc: CodePromptDescription.codePromptPlatformIsAndroid,
    ),
    FieldPrompt(
      word: 'isIOS',
      type: 'bool',
      desc: CodePromptDescription.codePromptPlatformIsIOS,
    ),
    FieldPrompt(
      word: 'isWindows',
      type: 'bool',
      desc: CodePromptDescription.codePromptPlatformIsWindows,
    ),
    FieldPrompt(
      word: 'isMacOS',
      type: 'bool',
      desc: CodePromptDescription.codePromptPlatformIsMacOS,
    ),
    FieldPrompt(
      word: 'isLinux',
      type: 'bool',
      desc: CodePromptDescription.codePromptPlatformIsLinux,
    ),
  ],
  'app': [
    FieldPrompt(
      word: 'versionName',
      type: 'string',
      desc: CodePromptDescription.codePromptAppVersionName,
    ),
    FieldPrompt(
      word: 'versionNumber',
      type: 'int',
      desc: CodePromptDescription.codePromptAppVersionNumber,
    ),
  ],
  'self': [
    FieldPrompt(
      word: 'devId',
      type: 'string',
      desc: CodePromptDescription.codePromptDeviceSelfId,
    ),
    FieldPrompt(
      word: 'devName',
      type: 'string',
      desc: CodePromptDescription.codePromptDeviceSelfName,
    ),
  ],
  'crypto': [
    FunctionPrompt(
      word: 'calcMD5',
      returnType: 'string',
      desc: CodePromptDescription.codePromptCryptoMD5,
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
      desc: CodePromptDescription.codePromptCryptoSHA1,
    ),
    FunctionPrompt(
      word: 'calcSHA256',
      returnType: 'string',
      parameters: {
        'content':'string'
      },
      desc: CodePromptDescription.codePromptCryptoSHA256,
    ),
  ],
  'base64': [
    FunctionPrompt(
      word: 'encode',
      returnType: 'string',
      desc: CodePromptDescription.codePromptBase64Encode,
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
      desc: CodePromptDescription.codePromptBase64Decode,
    ),
  ],
  'regex': [
    FunctionPrompt(
      word: 'match',
      returnType: 'table',
      desc: CodePromptDescription.codePromptRegexMatch,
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
      desc: CodePromptDescription.codePromptRegexMatchGroups,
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
      desc: CodePromptDescription.codePromptHttpGet,
      parameters: {
        'url': 'string',
        'options': 'table',
      },
    ),
    FunctionPrompt(
      word: 'postAsync',
      returnType: 'table',
      desc: CodePromptDescription.codePromptHttpPost,
      parameters: {
        'url': 'string',
        'options': 'table',
        'body': 'table?',
      },
    ),
    FunctionPrompt(
      word: 'putAsync',
      returnType: 'table',
      desc: CodePromptDescription.codePromptPut,
      parameters: {
        'url': 'string',
        'options': 'table',
        'body': 'table?',
      },
    ),
    FunctionPrompt(
      word: 'deleteAsync',
      returnType: 'table',
      desc: CodePromptDescription.codePromptDelete,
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
      desc: CodePromptDescription.codePromptTaskCreate,
      parameters: {
      },
    ),
  ]
};