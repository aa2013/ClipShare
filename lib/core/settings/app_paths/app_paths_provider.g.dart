// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_paths_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
///应用路径集合
///
///存储类路径（文件存储根路径/图片存储路径）在平台默认值的基础上叠加数据库配置，
///依赖 appDb 读取配置表；数据库打开路径不依赖本 provider，不会形成循环依赖。
///[customPathConfig] 已由 main 在 runApp 前初始化。

@ProviderFor(appPaths)
final appPathsProvider = AppPathsProvider._();

///应用路径集合
///
///存储类路径（文件存储根路径/图片存储路径）在平台默认值的基础上叠加数据库配置，
///依赖 appDb 读取配置表；数据库打开路径不依赖本 provider，不会形成循环依赖。
///[customPathConfig] 已由 main 在 runApp 前初始化。

final class AppPathsProvider
    extends
        $FunctionalProvider<AsyncValue<AppPaths>, AppPaths, FutureOr<AppPaths>>
    with $FutureModifier<AppPaths>, $FutureProvider<AppPaths> {
  ///应用路径集合
  ///
  ///存储类路径（文件存储根路径/图片存储路径）在平台默认值的基础上叠加数据库配置，
  ///依赖 appDb 读取配置表；数据库打开路径不依赖本 provider，不会形成循环依赖。
  ///[customPathConfig] 已由 main 在 runApp 前初始化。
  AppPathsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appPathsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appPathsHash();

  @$internal
  @override
  $FutureProviderElement<AppPaths> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<AppPaths> create(Ref ref) {
    return appPaths(ref);
  }
}

String _$appPathsHash() => r'56f6744cb163c682e75b4b86a4df350ac845e73a';
