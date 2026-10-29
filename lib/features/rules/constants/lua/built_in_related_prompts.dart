
import 'package:clipshare/shared/enums/code_prompt_description.dart';
import 'package:clipshare/shared/models/re-editor/field_prompt.dart';
import 'package:clipshare/shared/models/re-editor/function_prompt.dart';
import 'package:re_editor/re_editor.dart';

//lua原生补全提示
const Map<String, List<CodePrompt>> luaBuiltinRelatedPrompts = {
  // ================= MATH =================
  'math': [
    FunctionPrompt(
      word: 'abs',
      returnType: 'number',
      parameters: {'x': 'number'},
      desc: CodePromptDescription.codePromptMathAbs,
    ),
    FunctionPrompt(
      word: 'acos',
      returnType: 'number',
      parameters: {'x': 'number'},
      desc: CodePromptDescription.codePromptMathAcos,
    ),
    FunctionPrompt(
      word: 'asin',
      returnType: 'number',
      parameters: {'x': 'number'},
      desc: CodePromptDescription.codePromptMathAsin,
    ),
    FunctionPrompt(
      word: 'atan',
      returnType: 'number',
      parameters: {'y': 'number', 'x': 'number?'},
      desc: CodePromptDescription.codePromptMathAtan,
    ),
    FunctionPrompt(
      word: 'ceil',
      returnType: 'number',
      parameters: {'x': 'number'},
      desc: CodePromptDescription.codePromptMathCeil,
    ),
    FunctionPrompt(
      word: 'cos',
      returnType: 'number',
      parameters: {'x': 'number'},
      desc: CodePromptDescription.codePromptMathCos,
    ),
    FunctionPrompt(
      word: 'deg',
      returnType: 'number',
      parameters: {'x': 'number'},
      desc: CodePromptDescription.codePromptMathDeg,
    ),
    FunctionPrompt(
      word: 'exp',
      returnType: 'number',
      parameters: {'x': 'number'},
      desc: CodePromptDescription.codePromptMathExp,
    ),
    FunctionPrompt(
      word: 'floor',
      returnType: 'number',
      parameters: {'x': 'number'},
      desc: CodePromptDescription.codePromptMathFloor,
    ),
    FunctionPrompt(
      word: 'fmod',
      returnType: 'number',
      parameters: {'x': 'number', 'y': 'number'},
      desc: CodePromptDescription.codePromptMathFmod,
    ),
    FieldPrompt(
      word: 'huge',
      type: 'number',
      desc: CodePromptDescription.codePromptMathHuge,
    ),
    FunctionPrompt(
      word: 'log',
      returnType: 'number',
      parameters: {'x': 'number', 'base': 'number?'},
      desc: CodePromptDescription.codePromptMathLog,
    ),
    FunctionPrompt(
      word: 'max',
      returnType: 'number',
      parameters: {'...': 'number'},
      desc: CodePromptDescription.codePromptMathMax,
    ),
    FieldPrompt(
      word: 'maxinteger',
      type: 'integer',
      desc: CodePromptDescription.codePromptMathMaxInteger,
    ),
    FunctionPrompt(
      word: 'min',
      returnType: 'number',
      parameters: {'...': 'number'},
      desc: CodePromptDescription.codePromptMathMin,
    ),
    FieldPrompt(
      word: 'mininteger',
      type: 'integer',
      desc: CodePromptDescription.codePromptMathMinInteger,
    ),
    FunctionPrompt(
      word: 'modf',
      returnType: 'number, number',
      parameters: {'x': 'number'},
      desc: CodePromptDescription.codePromptMathModf,
    ),
    FieldPrompt(
      word: 'pi',
      type: 'number',
      desc: CodePromptDescription.codePromptMathPi,
    ),
    FunctionPrompt(
      word: 'rad',
      returnType: 'number',
      parameters: {'x': 'number'},
      desc: CodePromptDescription.codePromptMathRad,
    ),
    FunctionPrompt(
      word: 'random',
      returnType: 'number',
      parameters: {'m': 'number?', 'n': 'number?'},
      desc: CodePromptDescription.codePromptMathRandom,
    ),
    FunctionPrompt(
      word: 'randomseed',
      returnType: 'void',
      parameters: {'x': 'number'},
      desc: CodePromptDescription.codePromptMathRandomSeed,
    ),
    FunctionPrompt(
      word: 'sin',
      returnType: 'number',
      parameters: {'x': 'number'},
      desc: CodePromptDescription.codePromptMathSin,
    ),
    FunctionPrompt(
      word: 'sqrt',
      returnType: 'number',
      parameters: {'x': 'number'},
      desc: CodePromptDescription.codePromptMathSqrt,
    ),
    FunctionPrompt(
      word: 'tan',
      returnType: 'number',
      parameters: {'x': 'number'},
      desc: CodePromptDescription.codePromptMathTan,
    ),
    FunctionPrompt(
      word: 'tointeger',
      returnType: 'integer?',
      parameters: {'x': 'number'},
      desc: CodePromptDescription.codePromptMathToInteger,
    ),
    FunctionPrompt(
      word: 'type',
      returnType: 'string?',
      parameters: {'x': 'number'},
      desc: CodePromptDescription.codePromptMathType,
    ),
    FunctionPrompt(
      word: 'ult',
      returnType: 'bool',
      parameters: {'m': 'integer', 'n': 'integer'},
      desc: CodePromptDescription.codePromptMathUlt,
    ),
  ],

  // ================= STRING =================
  'string': [
    FunctionPrompt(
      word: 'byte',
      returnType: 'number',
      parameters: {'s': 'string', 'i': 'number?', 'j': 'number?'},
      desc: CodePromptDescription.codePromptStringByte,
    ),
    FunctionPrompt(
      word: 'char',
      returnType: 'string',
      parameters: {'...': 'number'},
      desc: CodePromptDescription.codePromptStringChar,
    ),
    FunctionPrompt(
      word: 'dump',
      returnType: 'string',
      parameters: {'func': 'function', 'strip': 'bool?'},
      desc: CodePromptDescription.codePromptStringDump,
    ),
    FunctionPrompt(
      word: 'len',
      returnType: 'number',
      parameters: {'s': 'string'},
      desc: CodePromptDescription.codePromptStringLen,
    ),
    FunctionPrompt(
      word: 'sub',
      returnType: 'string',
      parameters: {'s': 'string'},
      desc: CodePromptDescription.codePromptStringSub,
    ),
    FunctionPrompt(
      word: 'find',
      returnType: 'number',
      parameters: {'s': 'string'},
      desc: CodePromptDescription.codePromptStringFind,
    ),
    FunctionPrompt(
      word: 'format',
      returnType: 'string',
      parameters: {'fmt': 'string'},
      desc: CodePromptDescription.codePromptStringFormat,
    ),
    FunctionPrompt(
      word: 'gmatch',
      returnType: 'iterator',
      parameters: {'s': 'string', 'pattern': 'string'},
      desc: CodePromptDescription.codePromptStringGMatch,
    ),
    FunctionPrompt(
      word: 'gsub',
      returnType: 'string, number',
      parameters: {'s': 'string', 'pattern': 'string', 'repl': 'string|function|table', 'n': 'number?'},
      desc: CodePromptDescription.codePromptStringGSub,
    ),
    FunctionPrompt(
      word: 'lower',
      returnType: 'string',
      parameters: {'s': 'string'},
      desc: CodePromptDescription.codePromptStringLower,
    ),
    FunctionPrompt(
      word: 'match',
      returnType: 'any',
      parameters: {'s': 'string', 'pattern': 'string', 'init': 'number?'},
      desc: CodePromptDescription.codePromptStringMatch,
    ),
    FunctionPrompt(
      word: 'pack',
      returnType: 'string',
      parameters: {'fmt': 'string', '...': 'any'},
      desc: CodePromptDescription.codePromptStringPack,
    ),
    FunctionPrompt(
      word: 'packsize',
      returnType: 'number',
      parameters: {'fmt': 'string'},
      desc: CodePromptDescription.codePromptStringPackSize,
    ),
    FunctionPrompt(
      word: 'rep',
      returnType: 'string',
      parameters: {'s': 'string', 'n': 'number', 'sep': 'string?'},
      desc: CodePromptDescription.codePromptStringRep,
    ),
    FunctionPrompt(
      word: 'reverse',
      returnType: 'string',
      parameters: {'s': 'string'},
      desc: CodePromptDescription.codePromptStringReverse,
    ),
    FunctionPrompt(
      word: 'upper',
      returnType: 'string',
      parameters: {'s': 'string'},
      desc: CodePromptDescription.codePromptStringUpper,
    ),
    FunctionPrompt(
      word: 'unpack',
      returnType: 'any',
      parameters: {'fmt': 'string', 's': 'string', 'pos': 'number?'},
      desc: CodePromptDescription.codePromptStringUnpack,
    ),
  ],

  // ================= TABLE =================
  'table': [
    FunctionPrompt(
      word: 'insert',
      returnType: 'void',
      parameters: {'t': 'table'},
      desc: CodePromptDescription.codePromptTableInsert,
    ),
    FunctionPrompt(
      word: 'move',
      returnType: 'table',
      parameters: {'a1': 'table', 'f': 'number', 'e': 'number', 't': 'number', 'a2': 'table?'},
      desc: CodePromptDescription.codePromptTableMove,
    ),
    FunctionPrompt(
      word: 'pack',
      returnType: 'table',
      parameters: {'...': 'any'},
      desc: CodePromptDescription.codePromptTablePack,
    ),
    FunctionPrompt(
      word: 'remove',
      returnType: 'any',
      parameters: {'t': 'table'},
      desc: CodePromptDescription.codePromptTableRemove,
    ),
    FunctionPrompt(
      word: 'sort',
      returnType: 'void',
      parameters: {'t': 'table'},
      desc: CodePromptDescription.codePromptTableSort,
    ),
    FunctionPrompt(
      word: 'concat',
      returnType: 'string',
      parameters: {'t': 'table'},
      desc: CodePromptDescription.codePromptTableConcat,
    ),
    FunctionPrompt(
      word: 'unpack',
      returnType: 'any',
      parameters: {'t': 'table', 'i': 'number?', 'j': 'number?'},
      desc: CodePromptDescription.codePromptTableUnpack,
    ),
  ],

  // ================= UTF8 =================
  'utf8': [
    FunctionPrompt(
      word: 'len',
      returnType: 'number',
      parameters: {'s': 'string'},
      desc: CodePromptDescription.codePromptUtf8Len,
    ),
    FunctionPrompt(
      word: 'char',
      returnType: 'string',
      parameters: {'...': 'number'},
      desc: CodePromptDescription.codePromptUtf8Char,
    ),
    FieldPrompt(
      word: 'charpattern',
      type: 'string',
      desc: CodePromptDescription.codePromptUtf8CharPattern,
    ),
    FunctionPrompt(
      word: 'codes',
      returnType: 'iterator',
      parameters: {'s': 'string'},
      desc: CodePromptDescription.codePromptUtf8Codes,
    ),
    FunctionPrompt(
      word: 'codepoint',
      returnType: 'number',
      parameters: {'s': 'string', 'i': 'number?', 'j': 'number?'},
      desc: CodePromptDescription.codePromptUtf8CodePoint,
    ),
    FunctionPrompt(
      word: 'offset',
      returnType: 'number?',
      parameters: {'s': 'string', 'n': 'number', 'i': 'number?'},
      desc: CodePromptDescription.codePromptUtf8Offset,
    ),
  ],

  // ================= OS（安全子集） =================
  'os': [
    FunctionPrompt(
      word: 'clock',
      returnType: 'number',
      parameters: {},
      desc: CodePromptDescription.codePromptOsClock,
    ),
    FunctionPrompt(
      word: 'date',
      returnType: 'string',
      parameters: {},
      desc: CodePromptDescription.codePromptOsDate,
    ),
    FunctionPrompt(
      word: 'time',
      returnType: 'number',
      parameters: {},
      desc: CodePromptDescription.codePromptOsTime,
    ),
    FunctionPrompt(
      word: 'difftime',
      returnType: 'number',
      parameters: {'t1': 'number', 't2': 'number'},
      desc: CodePromptDescription.codePromptOsDiffTime,
    ),
  ],
};