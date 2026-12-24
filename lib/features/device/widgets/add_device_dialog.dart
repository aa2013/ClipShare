import 'dart:async';

import 'package:clipshare/core/constants/network_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/services/permission/permission_handler_facade.dart';
import 'package:clipshare/core/services/permission/permission_helper.dart';
import 'package:clipshare/core/services/transport/socket/direct/direct_provider.dart';
import 'package:clipshare/core/services/transport/socket/forward/forward_server_provider.dart';
import 'package:clipshare/features/device/models/qr_device_connection_info.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/routing/app_routes.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/parallerl_task.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/base/dialog_footer_row.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// IP 输入框标签；地址字段名在各语言下保持原样。
const _ipLabel = 'IP';

/// 弹窗最大宽度：面板只有 IP/端口两列，收窄避免 IP 输入框过长。
const _dialogMaxWidth = 380.0;

/// 端口输入框固定宽度，避免与 IP 输入框等分后随弹窗缩放。
const _portFieldWidth = 110.0;

/// 端口取值范围提示，与端口校验的 1-65535 一致。
const _portRangeError = '1-65535';

/// 弹窗次要正文（开关标签、错误行）字号。
const _secondaryFontSize = 13.0;

/// 连接按钮环形进度的尺寸。
const _connectProgressSize = 16.0;

class AddDeviceDialog extends ConsumerStatefulWidget {
  const AddDeviceDialog({super.key});

  @override
  ConsumerState<AddDeviceDialog> createState() {
    return _AddDeviceDialogState();
  }
}

class _AddDeviceDialogState extends ConsumerState<AddDeviceDialog> {
  final tag = 'AddDeviceDialog';
  final _ipEditor = TextEditingController();
  final _portEditor = TextEditingController()..text = port.toString();
  final _forwardIdEditor = TextEditingController();

  /// 直连 IP 格式错误提示，点击连接后才展示。
  var _showIpErr = false;

  /// 端口格式错误提示，点击连接后才展示。
  var _showPortErr = false;

  /// 中转设备 ID 为空提示，点击连接后才展示。
  var _showForwardIdErr = false;

  /// 最近一次连接失败，失败后保留弹窗并在正文展示错误行。
  var _connectErr = false;

  /// 是否使用中转连接（按设备 ID 连接）。
  var _forwardMode = false;

  /// 连接请求进行中：输入与操作都不可用，等待超时或连接结果。
  var _connecting = false;

  /// 当前连接请求的取消令牌源，取消或关闭弹窗时中止在途连接。
  CancelTokenSource? _connectTokenSource;

  DirectNotifier get sktService => ref.read(directProvider.notifier);
  ForwardServerNotifier get forwardServer => ref.read(forwardServerProvider.notifier);

  /// 需要展示的错误行：按当前模式收集字段校验错误与连接失败提示。
  List<String> get _errorTexts {
    if (_forwardMode) {
      return [
        if (_showForwardIdErr) l10n.pleaseInput,
        if (_connectErr) l10n.connectFailed,
      ];
    }
    return [
      if (_showIpErr) l10n.errorFormatIp,
      if (_showPortErr) _portRangeError,
      if (_connectErr) l10n.connectFailed,
    ];
  }

  @override
  void dispose() {
    _cancelPendingConnect();
    _ipEditor.dispose();
    _portEditor.dispose();
    _forwardIdEditor.dispose();
    super.dispose();
  }

  /// 取消在途连接请求；无在途请求时无副作用。
  void _cancelPendingConnect() {
    _connectTokenSource?.cancel();
    _connectTokenSource = null;
  }

  /// 关闭本弹窗；连接期间可能被其他弹窗压住，按本弹窗路由精确关闭。
  void _close() {
    _cancelPendingConnect();
    final route = ModalRoute.of(context);
    final navigator = Navigator.of(context);
    if (route == null) {
      navigator.pop();
      return;
    }
    if (route.isCurrent) {
      navigator.pop();
      return;
    }
    // 栈顶不是本弹窗时 pop 会误关上层弹窗，改为直接摘除本弹窗路由。
    navigator.removeRoute(route);
  }

  /// 切换直连/中转模式；未连接中转服务器时拒绝进入中转模式。
  bool _onForwardModeChanged(bool value) {
    if (_connecting) {
      return false;
    }
    if (value && !forwardServer.connected) {
      dialogManager.tips(context, text: l10n.forwardServerNotConnected);
      return false;
    }
    setState(() {
      _forwardMode = value;
      _showIpErr = false;
      _showPortErr = false;
      _showForwardIdErr = false;
      _connectErr = false;
    });
    return true;
  }

  /// 发起连接：先校验当前模式输入，成功关闭弹窗，失败保留并展示错误行。
  Future<void> _connect() async {
    if (_connecting) {
      return;
    }
    setState(() {
      _connectErr = false;
      if (_forwardMode) {
        _showForwardIdErr = _forwardIdEditor.text.trim().isEmpty;
      } else {
        _showIpErr = !_ipEditor.text.isIPv4 && !_ipEditor.text.isIPv6;
        _showPortErr = !_portEditor.text.isPort;
      }
    });
    final inputValid = _forwardMode
        ? !_showForwardIdErr
        : !_showIpErr && !_showPortErr;
    if (!inputValid) {
      return;
    }
    // 中转模式依赖中转服务器；未连接时无法发出中转连接请求。
    if (_forwardMode && !forwardServer.connected) {
      unawaited(dialogManager.tips(context, text: l10n.forwardServerNotConnected));
      return;
    }
    final tokenSource = CancelTokenSource();
    _connectTokenSource = tokenSource;
    setState(() => _connecting = true);
    final success = await _requestConnection(tokenSource.token);
    // 弹窗已关闭或已取消本次连接时忽略迟到的连接结果。
    if (!identical(_connectTokenSource, tokenSource)) {
      return;
    }
    _connectTokenSource = null;
    if (!mounted) {
      return;
    }
    if (success) {
      toast.success(context, l10n.connectSuccess);
      _close();
      return;
    }
    setState(() {
      _connectErr = true;
      _connecting = false;
    });
    toast.error(context, l10n.connectFailed);
  }

  /// 按当前模式执行一次连接，[cancelToken] 用于取消在途连接，返回是否成功。
  Future<bool> _requestConnection(CancelToken cancelToken) {
    if (_forwardMode) {
      return forwardServer.connectDevice(_forwardIdEditor.text.trim(), cancelToken: cancelToken);
    }
    // 直连失败由返回值判定；onErr 只在异常路径触发，仅用于记录日志。
    return sktService.connect(
      _ipEditor.text,
      port: int.parse(_portEditor.text),
      onErr: (err) => logger.debug(tag, err),
      cancelToken: cancelToken,
    );
  }

  /// 打开二维码扫描页，按扫描结果自动尝试直连与中转。
  Future<void> _scanAndConnect() async {
    var hasPerm = await PermissionHelper.testCameraPerm();
    if (!hasPerm) {
      await PermissionHelper.reqCameraPerm();
      hasPerm = await PermissionHelper.testCameraPerm();
      if (!hasPerm) {
        if (mounted) {
          await dialogManager.tips(
            context,
            text: l10n.noCameraPermission,
            actions: const .new(confirm: DialogAction(onPressed: openAppSettings)),
          );
        }
        return;
      }
    }
    if (!mounted) {
      return;
    }
    final json = await context.pushNamed<Map<String, dynamic>>(AppRoutes.qrScanner.name);
    if (!mounted) {
      return;
    }
    if (json == null) {
      await dialogManager.tips(context, text: l10n.qrCodeScanError);
      logger.warn(tag, 'scan result is null');
      return;
    }
    try {
      final result = QRDeviceConnectionInfo.fromJson(json);
      if (!mounted) {
        return;
      }
      await _attemptConnect(result);
    } catch (err, stack) {
      logger.error(tag, err, stack);
      if (mounted) {
        await dialogManager.tips(context, text: '$err, $stack');
      }
    }
  }

  /// 依次尝试扫描结果中的直连地址，全部失败后回退到中转连接。
  Future<void> _attemptConnect(QRDeviceConnectionInfo result) async {
    final loading = dialogManager.loading(
      context,
      loadingText: l10n.attemptingToConnect,
    );
    var connected = false;
    try {
      connected = await _connectScanned(result);
    } catch (err, stack) {
      logger.error(tag, err, stack);
    } finally {
      // 加载弹窗不可点遮罩关闭，任何路径都必须主动关闭，避免残留。
      final closed = await loading.close();
      if (!closed) {
        logger.warn(tag, 'close loading dialog failed. id=${loading.id}');
      }
    }
    if (!mounted) {
      return;
    }
    if (connected) {
      _close();
      return;
    }
    await dialogManager.tips(context, text: l10n.connectFailed);
  }

  /// 按扫描结果逐个地址尝试连接，全部失败后尝试中转；返回是否连接成功。
  Future<bool> _connectScanned(QRDeviceConnectionInfo result) async {
    final interfaces = result.interfaces;
    for (var itf in interfaces) {
      for (var address in itf.addresses) {
        if (!mounted) {
          return false;
        }
        logger.debug(tag, 'address $address');
        final success = await sktService.connect(address);
        if (success) {
          return true;
        }
      }
    }
    if (!mounted) {
      return false;
    }
    // 本地直连全部失败后尝试中转连接。
    final forwardHost = forwardServer.forwardServerHost;
    final forwardPort = forwardServer.forwardServerPort;
    if (forwardHost == null || forwardPort == null) {
      return false;
    }
    return forwardServer.connectDevice(result.id);
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.cSpacings;
    final viewInsets = context.media.viewInsets;
    final errorTexts = _errorTexts;
    // 键盘弹出后剩余高度不足以放下整块面板时，正文收缩滚动，避免纵向溢出。
    final maxHeight = (context.screenHeight - viewInsets.bottom - sp.sp4 * 2).clamp(0.0, double.infinity);
    return Padding(
      // 小屏软键盘弹出时整体上移，避免面板被键盘遮住。
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: CDialogPanel(
        title: l10n.addDeviceDialogTitle,
        maxWidth: _dialogMaxWidth,
        maxHeight: maxHeight,
        body: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_forwardMode) _buildForwardIdField() else _buildDirectFields(),
              SizedBox(height: sp.sp3),
              _buildForwardModeRow(),
              if (errorTexts.isNotEmpty) ...[
                SizedBox(height: sp.sp3),
                _buildErrorTexts(errorTexts),
              ],
            ],
          ),
        ),
        actions: [
          DialogFooterRow(
            // 小屏扫码是另一种添加入口，独立放在按钮行左侧。
            leading: [
              if (isMobile)
                CIconButton(
                  tooltip: l10n.scan,
                  icon: const Icon(MdiIcons.qrcodeScan),
                  onPressed: _connecting ? null : _scanAndConnect,
                ),
            ],
            actions: [
              CButton(
                label: l10n.dialogCancelText,
                tone: CButtonTone.plain,
                onPressed: _close,
              ),
              CButton(
                onPressed: _connecting ? null : _connect,
                child: _buildConnectButtonChild(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 直连字段：IP 占满剩余宽度，端口使用固定宽度。
  Widget _buildDirectFields() {
    final sp = context.cSpacings;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: CInput(
            controller: _ipEditor,
            label: _ipLabel,
            mono: true,
            autofocus: true,
            enabled: !_connecting,
            onChanged: (_) {
              if (_showIpErr) {
                setState(() => _showIpErr = false);
              }
            },
            onSubmitted: (_) => _connect(),
          ),
        ),
        SizedBox(width: sp.sp3),
        SizedBox(
          width: _portFieldWidth,
          child: CInput(
            controller: _portEditor,
            label: l10n.port,
            mono: true,
            enabled: !_connecting,
            keyboardType: TextInputType.number,
            // keyboardType 只影响软键盘，物理键盘仍可输入字母，需再按字符过滤。
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) {
              if (_showPortErr) {
                setState(() => _showPortErr = false);
              }
            },
            onSubmitted: (_) => _connect(),
          ),
        ),
      ],
    );
  }

  /// 中转字段：按设备 ID 连接中转服务器。
  Widget _buildForwardIdField() {
    return CInput(
      controller: _forwardIdEditor,
      label: l10n.deviceId,
      mono: true,
      autofocus: true,
      enabled: !_connecting,
      onChanged: (_) {
        if (_showForwardIdErr) {
          setState(() => _showForwardIdErr = false);
        }
      },
      onSubmitted: (_) => _connect(),
    );
  }

  /// 中转模式开关行：整行可点，连接中禁用。
  Widget _buildForwardModeRow() {
    final sp = context.cSpacings;
    final colors = context.appColors;
    final radii = context.cRadii;
    return CRowTile(
      animated: true,
      radius: radii.borderMd,
      hoverTint: colors.brandHoverBg,
      padding: EdgeInsets.symmetric(
        horizontal: sp.sp1,
        vertical: sp.sp1,
      ),
      onTap: _connecting ? null : () => _onForwardModeChanged(!_forwardMode),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.forwardMode,
              style: TextStyle(fontSize: _secondaryFontSize, color: colors.ink2),
            ),
          ),
          CSwitch(
            value: _forwardMode,
            disabled: _connecting,
            onChanged: _onForwardModeChanged,
          ),
        ],
      ),
    );
  }

  /// 错误行：每个校验错误单独一行，与连接失败提示共用错误区。
  Widget _buildErrorTexts(List<String> texts) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    final style = TextStyle(fontSize: _secondaryFontSize, color: colors.danger);
    return Semantics(
      // 校验/连接结果变化时由读屏播报。
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var index = 0; index < texts.length; index++) ...[
            if (index > 0) SizedBox(height: sp.sp1),
            Text(texts[index], style: style),
          ],
        ],
      ),
    );
  }

  /// 连接按钮内容：连接中显示环形进度，用不可见文案保持按钮宽度不跳。
  Widget _buildConnectButtonChild() {
    return Semantics(
      // 连接中隐藏文案后补充语义名称，避免读屏只剩无名禁用按钮。
      label: _connecting ? l10n.attemptingToConnect : null,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Visibility(
            visible: !_connecting,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: Text(l10n.connect),
          ),
          if (_connecting)
            SizedBox(
              width: _connectProgressSize,
              height: _connectProgressSize,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: context.appColors.brandFill,
              ),
            ),
        ],
      ),
    );
  }
}
