import 'dart:async';

import 'package:clipshare/core/platform/channels/android/android_channel_provider.dart';
import 'package:clipshare/core/platform/channels/android/events/screen_opened_event.dart';
import 'package:clipshare/core/services/transport/socket/session/screen_missing_data_provider.dart';
import 'package:clipshare/core/services/transport/socket/session/session_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 可控屏幕事件源的假 Android 通道：测试直接向流中投递屏幕事件
class _FakeAndroidChannelNotifier extends AndroidChannelNotifier {
  final events = StreamController<ScreenEvent>.broadcast();

  @override
  void build() {}

  @override
  Stream<ScreenEvent> get screenEvents => events.stream;
}

/// 记录调用次数的假会话服务，其余方法保持默认实现
class _FakeSessionNotifier extends SessionNotifier {
  var requestCount = 0;

  /// 为 true 时模拟会话在请求瞬间断开
  var throwOnRequest = false;

  @override
  void build() {}

  @override
  Future<void> requestMissingData([String? devId]) async {
    requestCount++;
    if (throwOnRequest) {
      throw Exception('device not connected');
    }
  }
}

void main() {
  late _FakeAndroidChannelNotifier channel;
  late _FakeSessionNotifier session;
  late ProviderContainer container;

  setUp(() {
    channel = _FakeAndroidChannelNotifier();
    session = _FakeSessionNotifier();
    container = ProviderContainer(
      overrides: [
        androidChannelProvider.overrideWith(() => channel),
        sessionProvider.overrideWith(() => session),
      ],
    );
    // 挂载亮屏补数服务，使其开始订阅屏幕事件
    container.read(screenMissingDataProvider);
  });

  tearDown(() {
    container.dispose();
    channel.events.close();
  });

  /// 等待事件流投递与异步补数请求完成
  Future<void> settle() async {
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
  }

  test('亮屏事件触发一次无参补数请求', () async {
    channel.events.add(const ScreenOpenedEvent());
    await settle();

    expect(session.requestCount, 1);
  });

  test('息屏与解锁事件不触发补数', () async {
    channel.events.add(const ScreenClosedEvent());
    channel.events.add(const ScreenUnlockedEvent());
    await settle();

    expect(session.requestCount, 0);
  });

  test('补数请求抛出断连异常时服务不向外传播', () async {
    session.throwOnRequest = true;
    channel.events.add(const ScreenOpenedEvent());
    await settle();

    // 异常被服务内部吞掉，后续亮屏仍能正常发起请求
    session.throwOnRequest = false;
    channel.events.add(const ScreenOpenedEvent());
    await settle();
    expect(session.requestCount, 2);
  });
}
