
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
      desc: .codePromptMathAbs,
    ),
    FunctionPrompt(
      word: 'acos',
      returnType: 'number',
      parameters: {'x': 'number'},
      desc: .codePromptMathAcos,
    ),
    FunctionPrompt(
      word: 'asin',
      returnType: 'number',
      parameters: {'x': 'number'},
      desc: .codePromptMathAsin,
    ),
    FunctionPrompt(
      word: 'atan',
      returnType: 'number',
      parameters: {'y': 'number', 'x': 'number?'},
      desc: .codePromptMathAtan,
    ),
    FunctionPrompt(
      word: 'ceil',
      returnType: 'number',
      parameters: {'x': 'number'},
      desc: .codePromptMathCeil,
    ),
    FunctionPrompt(
      word: 'cos',
      returnType: 'number',
      parameters: {'x': 'number'},
      desc: .codePromptMathCos,
    ),
    FunctionPrompt(
      word: 'deg',
      returnType: 'number',
      parameters: {'x': 'number'},
      desc: .codePromptMathDeg,
    ),
    FunctionPrompt(
      word: 'exp',
      returnType: 'number',
      parameters: {'x': 'number'},
      desc: .codePromptMathExp,
    ),
    FunctionPrompt(
      word: 'floor',
      returnType: 'number',
      parameters: {'x': 'number'},
      desc: .codePromptMathFloor,
    ),
    FunctionPrompt(
      word: 'fmod',
      returnType: 'number',
      parameters: {'x': 'number', 'y': 'number'},
      desc: .codePromptMathFmod,
    ),
    FieldPrompt(
      word: 'huge',
      type: 'number',
      desc: .codePromptMathHuge,
    ),
    FunctionPrompt(
      word: 'log',
      returnType: 'number',
      parameters: {'x': 'number', 'base': 'number?'},
      desc: .codePromptMathLog,
    ),
    FunctionPrompt(
      word: 'max',
      returnType: 'number',
      parameters: {'...': 'number'},
      desc: .codePromptMathMax,
    ),
    FieldPrompt(
      word: 'maxinteger',
      type: 'integer',
      desc: .codePromptMathMaxInteger,
    ),
    FunctionPrompt(
      word: 'min',
      returnType: 'number',
      parameters: {'...': 'number'},
      desc: .codePromptMathMin,
    ),
    FieldPrompt(
      word: 'mininteger',
      type: 'integer',
      desc: .codePromptMathMinInteger,
    ),
    FunctionPrompt(
      word: 'modf',
      returnType: 'number, number',
      parameters: {'x': 'number'},
      desc: .codePromptMathModf,
    ),
    FieldPrompt(
      word: 'pi',
      type: 'number',
      desc: .codePromptMathPi,
    ),
    FunctionPrompt(
      word: 'rad',
      returnType: 'number',
      parameters: {'x': 'number'},
      desc: .codePromptMathRad,
    ),
    FunctionPrompt(
      word: 'random',
      returnType: 'number',
      parameters: {'m': 'number?', 'n': 'number?'},
      desc: .codePromptMathRandom,
    ),
    FunctionPrompt(
      word: 'randomseed',
      returnType: 'void',
      parameters: {'x': 'number'},
      desc: .codePromptMathRandomSeed,
    ),
    FunctionPrompt(
      word: 'sin',
      returnType: 'number',
      parameters: {'x': 'number'},
      desc: .codePromptMathSin,
    ),
    FunctionPrompt(
      word: 'sqrt',
      returnType: 'number',
      parameters: {'x': 'number'},
      desc: .codePromptMathSqrt,
    ),
    FunctionPrompt(
      word: 'tan',
      returnType: 'number',
      parameters: {'x': 'number'},
      desc: .codePromptMathTan,
    ),
    FunctionPrompt(
      word: 'tointeger',
      returnType: 'integer?',
      parameters: {'x': 'number'},
      desc: .codePromptMathToInteger,
    ),
    FunctionPrompt(
      word: 'type',
      returnType: 'string?',
      parameters: {'x': 'number'},
      desc: .codePromptMathType,
    ),
    FunctionPrompt(
      word: 'ult',
      returnType: 'bool',
      parameters: {'m': 'integer', 'n': 'integer'},
      desc: .codePromptMathUlt,
    ),
  ],

  // ================= STRING =================
  'string': [
    FunctionPrompt(
      word: 'byte',
      returnType: 'number',
      parameters: {'s': 'string', 'i': 'number?', 'j': 'number?'},
      desc: .codePromptStringByte,
    ),
    FunctionPrompt(
      word: 'char',
      returnType: 'string',
      parameters: {'...': 'number'},
      desc: .codePromptStringChar,
    ),
    FunctionPrompt(
      word: 'dump',
      returnType: 'string',
      parameters: {'func': 'function', 'strip': 'bool?'},
      desc: .codePromptStringDump,
    ),
    FunctionPrompt(
      word: 'len',
      returnType: 'number',
      parameters: {'s': 'string'},
      desc: .codePromptStringLen,
    ),
    FunctionPrompt(
      word: 'sub',
      returnType: 'string',
      parameters: {'s': 'string'},
      desc: .codePromptStringSub,
    ),
    FunctionPrompt(
      word: 'find',
      returnType: 'number',
      parameters: {'s': 'string'},
      desc: .codePromptStringFind,
    ),
    FunctionPrompt(
      word: 'format',
      returnType: 'string',
      parameters: {'fmt': 'string'},
      desc: .codePromptStringFormat,
    ),
    FunctionPrompt(
      word: 'gmatch',
      returnType: 'iterator',
      parameters: {'s': 'string', 'pattern': 'string'},
      desc: .codePromptStringGMatch,
    ),
    FunctionPrompt(
      word: 'gsub',
      returnType: 'string, number',
      parameters: {'s': 'string', 'pattern': 'string', 'repl': 'string|function|table', 'n': 'number?'},
      desc: .codePromptStringGSub,
    ),
    FunctionPrompt(
      word: 'lower',
      returnType: 'string',
      parameters: {'s': 'string'},
      desc: .codePromptStringLower,
    ),
    FunctionPrompt(
      word: 'match',
      returnType: 'any',
      parameters: {'s': 'string', 'pattern': 'string', 'init': 'number?'},
      desc: .codePromptStringMatch,
    ),
    FunctionPrompt(
      word: 'pack',
      returnType: 'string',
      parameters: {'fmt': 'string', '...': 'any'},
      desc: .codePromptStringPack,
    ),
    FunctionPrompt(
      word: 'packsize',
      returnType: 'number',
      parameters: {'fmt': 'string'},
      desc: .codePromptStringPackSize,
    ),
    FunctionPrompt(
      word: 'rep',
      returnType: 'string',
      parameters: {'s': 'string', 'n': 'number', 'sep': 'string?'},
      desc: .codePromptStringRep,
    ),
    FunctionPrompt(
      word: 'reverse',
      returnType: 'string',
      parameters: {'s': 'string'},
      desc: .codePromptStringReverse,
    ),
    FunctionPrompt(
      word: 'upper',
      returnType: 'string',
      parameters: {'s': 'string'},
      desc: .codePromptStringUpper,
    ),
    FunctionPrompt(
      word: 'unpack',
      returnType: 'any',
      parameters: {'fmt': 'string', 's': 'string', 'pos': 'number?'},
      desc: .codePromptStringUnpack,
    ),
  ],

  // ================= TABLE =================
  'table': [
    FunctionPrompt(
      word: 'insert',
      returnType: 'void',
      parameters: {'t': 'table'},
      desc: .codePromptTableInsert,
    ),
    FunctionPrompt(
      word: 'move',
      returnType: 'table',
      parameters: {'a1': 'table', 'f': 'number', 'e': 'number', 't': 'number', 'a2': 'table?'},
      desc: .codePromptTableMove,
    ),
    FunctionPrompt(
      word: 'pack',
      returnType: 'table',
      parameters: {'...': 'any'},
      desc: .codePromptTablePack,
    ),
    FunctionPrompt(
      word: 'remove',
      returnType: 'any',
      parameters: {'t': 'table'},
      desc: .codePromptTableRemove,
    ),
    FunctionPrompt(
      word: 'sort',
      returnType: 'void',
      parameters: {'t': 'table'},
      desc: .codePromptTableSort,
    ),
    FunctionPrompt(
      word: 'concat',
      returnType: 'string',
      parameters: {'t': 'table'},
      desc: .codePromptTableConcat,
    ),
    FunctionPrompt(
      word: 'unpack',
      returnType: 'any',
      parameters: {'t': 'table', 'i': 'number?', 'j': 'number?'},
      desc: .codePromptTableUnpack,
    ),
  ],

  // ================= UTF8 =================
  'utf8': [
    FunctionPrompt(
      word: 'len',
      returnType: 'number',
      parameters: {'s': 'string'},
      desc: .codePromptUtf8Len,
    ),
    FunctionPrompt(
      word: 'char',
      returnType: 'string',
      parameters: {'...': 'number'},
      desc: .codePromptUtf8Char,
    ),
    FieldPrompt(
      word: 'charpattern',
      type: 'string',
      desc: .codePromptUtf8CharPattern,
    ),
    FunctionPrompt(
      word: 'codes',
      returnType: 'iterator',
      parameters: {'s': 'string'},
      desc: .codePromptUtf8Codes,
    ),
    FunctionPrompt(
      word: 'codepoint',
      returnType: 'number',
      parameters: {'s': 'string', 'i': 'number?', 'j': 'number?'},
      desc: .codePromptUtf8CodePoint,
    ),
    FunctionPrompt(
      word: 'offset',
      returnType: 'number?',
      parameters: {'s': 'string', 'n': 'number', 'i': 'number?'},
      desc: .codePromptUtf8Offset,
    ),
  ],

  // ================= OS（安全子集） =================
  'os': [
    FunctionPrompt(
      word: 'clock',
      returnType: 'number',
      parameters: {},
      desc: .codePromptOsClock,
    ),
    FunctionPrompt(
      word: 'date',
      returnType: 'string',
      parameters: {},
      desc: .codePromptOsDate,
    ),
    FunctionPrompt(
      word: 'time',
      returnType: 'number',
      parameters: {},
      desc: .codePromptOsTime,
    ),
    FunctionPrompt(
      word: 'difftime',
      returnType: 'number',
      parameters: {'t1': 'number', 't2': 'number'},
      desc: .codePromptOsDiffTime,
    ),
  ],
};