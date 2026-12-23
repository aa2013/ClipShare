import 'package:clipshare/core/database/tables/app_info.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:flutter_test/flutter_test.dart';

AppInfo _appInfo({
  required String appId,
  required String devId,
  required String name,
  required String iconB64,
  int id = 0,
}) {
  return AppInfo(
    id: id,
    appId: appId,
    devId: devId,
    name: name,
    iconB64: iconB64,
  );
}

void main() {
  group('ClipboardSourceState.getAppInfoByAppId', () {
    test('来源库图标为空时用本机已安装应用图标补齐展示', () {
      final saved = _appInfo(id: 7, appId: 'pkg', devId: 'remote', name: 'Remote App', iconB64: '');
      final installed = _appInfo(appId: 'pkg', devId: 'self', name: 'Local App', iconB64: 'local-icon');
      final state = ClipboardSourceState(
        appInfos: {'pkg': saved},
        installedApps: {'pkg': installed},
      );

      final result = state.getAppInfoByAppId('pkg');

      expect(result, isNotNull);
      expect(result!.id, saved.id);
      expect(result.devId, saved.devId);
      expect(result.name, saved.name);
      expect(result.iconB64, installed.iconB64);
    });

    test('来源库已有图标时优先使用来源库内容', () {
      final saved = _appInfo(id: 7, appId: 'pkg', devId: 'remote', name: 'Remote App', iconB64: 'saved-icon');
      final installed = _appInfo(appId: 'pkg', devId: 'self', name: 'Local App', iconB64: 'local-icon');
      final state = ClipboardSourceState(
        appInfos: {'pkg': saved},
        installedApps: {'pkg': installed},
      );

      final result = state.getAppInfoByAppId('pkg');

      expect(result, same(saved));
    });

    test('来源库未命中时回退本机已安装应用', () {
      final installed = _appInfo(appId: 'pkg', devId: 'self', name: 'Local App', iconB64: 'local-icon');
      final state = ClipboardSourceState(
        appInfos: const {},
        installedApps: {'pkg': installed},
      );

      final result = state.getAppInfoByAppId('pkg');

      expect(result, same(installed));
    });

    test('appId 为空或未命中时返回 null', () {
      const state = ClipboardSourceState(
        appInfos: {},
        installedApps: {},
      );

      expect(state.getAppInfoByAppId(null), isNull);
      expect(state.getAppInfoByAppId('missing'), isNull);
    });
  });
}