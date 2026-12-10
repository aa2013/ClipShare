import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/keyboard_key_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/services.dart';
import 'package:hotkey_manager/hotkey_manager.dart';
import 'package:material_ui/material_ui.dart';

/// 热键录入控制器：暂存用户录入的修饰键、主键与展示文本
class HotKeyEditorController {
  List<HotKeyModifier>? modifiers;
  PhysicalKeyboardKey? keyboardKey;
  String keysDesc = '';
  String keyCodes = '';
}

/// 热键录入控件，聚焦后按物理按键录入组合键
class HotKeyEditor extends StatefulWidget {
  /// 初始展示的热键描述文本
  final String hotKey;

  /// 录入结果控制器
  final HotKeyEditorController controller;

  const HotKeyEditor({
    super.key,
    required this.hotKey,
    required this.controller,
  });

  @override
  State<StatefulWidget> createState() {
    return _HotKeyEditorState();
  }
}

class _HotKeyEditorState extends State<HotKeyEditor> {
  final _editor = TextEditingController();
  final _focusNode = FocusNode();
  PhysicalKeyboardKey? _key;
  final List<HotKeyModifier> _modifiers = [];
  var _keyCodes = '';

  @override
  void initState() {
    if (widget.hotKey.trim().isNotEmpty) {
      _editor.text = widget.hotKey;
    }
    super.initState();
  }

  /// 依据当前修饰键与主键刷新展示文本与热键码串
  void updateText() {
    var descList = _modifiers.map((e) => PhysicalKeyboardKeyExt.toModifyString(e)).toList(growable: true);
    //将modifiers以逗号分隔，然后以分号结尾
    _keyCodes = '${_modifiers.map((e) => e.physicalKeys[0].usbHidUsage).toList().join(',')};';
    if (_key != null) {
      _keyCodes += _key!.usbHidUsage.toString();
      descList.add(_key!.simpleLabel!);
    }
    _editor.text = descList.join(' + ');
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: _focusNode,
      onKeyEvent: (event) {
        var isKeyUp = event is KeyUpEvent;
        var key = event.physicalKey;
        const modifierOrder = PhysicalKeyboardKeyExt.modifierOrder;
        if (key.isModify) {
          //判断是否包含
          var isInclude = false;
          for (var saved in _modifiers) {
            if (saved.physicalKeys.contains(key)) {
              isInclude = true;
              break;
            }
          }
          if (isInclude && !isKeyUp && _modifiers.length != 1 && _key != null) {
            _modifiers.clear();
            _modifiers.add(key.toModify);
            _key = null;
          } else if (!isInclude) {
            _modifiers.add(key.toModify);
            _modifiers.sort((a, b) {
              var i = modifierOrder.indexOf(a);
              var j = modifierOrder.indexOf(b);
              return i.compareTo(j);
            });
          }
        } else {
          if (key.label != null) {
            _key = key;
          }
        }
        updateText();
      },
      child: CTextField(
        readOnly: true,
        controller: _editor,
        autofocus: true,
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          isDense: true,
          hintText: l10n.pleaseEnterHotKey,
          focusedBorder: const OutlineInputBorder(
            borderSide: BorderSide(color: Colors.blue),
          ),
        ),
        onTap: () {
          setState(() {
            _modifiers.clear();
            _key = null;
          });
        },
        onTapOutside: (event) {
          setState(() {
            _focusNode.unfocus();
            widget.controller.modifiers = _modifiers;
            widget.controller.keyboardKey = _key;
            widget.controller.keysDesc = _editor.text;
            widget.controller.keyCodes = _keyCodes;
          });
        },
      ),
    );
  }
}
