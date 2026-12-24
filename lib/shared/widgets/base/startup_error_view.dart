import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// 启动失败详情视图。
///
/// 展示错误摘要与完整堆栈，并提供一键复制错误详情，供启动页与根组件兜底页复用。
class StartupErrorView extends StatelessWidget {
  const StartupErrorView({super.key, required this.error, required this.stackTrace});

  /// 启动失败异常。
  final Object error;

  /// 异常堆栈。
  final StackTrace stackTrace;

  /// 将错误摘要与堆栈写入系统剪贴板，便于排查问题。
  void _copyErrorDetail() {
    Clipboard.setData(ClipboardData(text: '$error\n$stackTrace'));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            children: [
              Text('Initialization failed! Error: $error'),
              CIconButton(
                tooltip: 'Copy error detail',
                size: .sm,
                onPressed: _copyErrorDetail,
                icon: const Icon(
                  Icons.copy,
                  color: Colors.blueGrey,
                  size: 15,
                ),
              ),
            ],
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Text(stackTrace.toString()),
            ),
          ),
        ],
      ),
    );
  }
}

/// 启动失败兜底应用外壳。
///
/// 不依赖主题、本地化与业务 Provider，供 main 在 runApp 阶段或根 Provider 失败时直接展示错误页。
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key, required this.error, required this.stackTrace});

  /// 启动失败异常。
  final Object error;

  /// 异常堆栈。
  final StackTrace stackTrace;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: StartupErrorView(error: error, stackTrace: stackTrace),
        ),
      ),
    );
  }
}
