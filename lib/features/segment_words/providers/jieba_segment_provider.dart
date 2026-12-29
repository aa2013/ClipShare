import 'package:clipshare/core/services/model_resource/model_resource_provider.dart';
import 'package:clipshare/features/segment_words/providers/jieba_segment_service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'jieba_segment_provider.g.dart';

/// 全局唯一的分词服务实例。
///
/// keepAlive 保证 isolate 常驻、词典只加载一次，避免每次打开分词页重复初始化。
@Riverpod(keepAlive: true)
JiebaSegmentService jiebaSegmentService(Ref ref) {
  final service = JiebaSegmentService(
    resourceService: ref.watch(modelResourceServiceProvider),
  );
  ref.onDispose(service.dispose);
  return service;
}
