// ignore_for_file: implementation_imports, invalid_use_of_internal_member

import 'package:clipshare/shared/enums/popup_window/popup_kind.dart';
import 'package:flutter/src/widgets/_window.dart' as fw;
import 'package:nativeapi_flutter/nativeapi_flutter.dart';

/// 一个常驻弹窗的槽位。
///
/// 原生窗口首次创建后不再销毁，只切换显示与隐藏，页面状态得以保留。
class PopupWindowSlot {
  PopupWindowSlot({
    required this.kind,
    required this.title,
    required this.controller,
    required this.window,
  });

  final PopupKind kind;

  /// 弹窗标题，同时用于原生窗口标题与自绘标题栏。
  final String title;

  /// Flutter 侧窗口控制器，负责把独立视图挂到原生窗口。
  final fw.WindowController controller;

  /// 原生窗口句柄；平台未提供句柄时隐藏/显示退化为无操作。
  final Window? window;

  /// 原生窗口事件监听 id；null 表示未注册或已移除。
  ListenerId? listenerId;

  /// 弹窗当前是否可见。
  bool visible = true;

  /// 最近一次显示时间；用于抑制显示瞬间的意外失焦，避免窗口闪一下就消失。
  DateTime? shownAt;
}
