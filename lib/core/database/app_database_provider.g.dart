// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
///打开应用数据库
///
///数据库文件路径由 [resolveDatabasePath] 从全局 [customPathConfig]（main 在 runApp 前初始化）与平台目录解析而来

@ProviderFor(appDb)
final appDbProvider = AppDbProvider._();

///打开应用数据库
///
///数据库文件路径由 [resolveDatabasePath] 从全局 [customPathConfig]（main 在 runApp 前初始化）与平台目录解析而来

final class AppDbProvider
    extends
        $FunctionalProvider<
          AsyncValue<AppDatabase>,
          AppDatabase,
          FutureOr<AppDatabase>
        >
    with $FutureModifier<AppDatabase>, $FutureProvider<AppDatabase> {
  ///打开应用数据库
  ///
  ///数据库文件路径由 [resolveDatabasePath] 从全局 [customPathConfig]（main 在 runApp 前初始化）与平台目录解析而来
  AppDbProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appDbProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appDbHash();

  @$internal
  @override
  $FutureProviderElement<AppDatabase> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<AppDatabase> create(Ref ref) {
    return appDb(ref);
  }
}

String _$appDbHash() => r'f81b694d2519ae8178551fb2c7278a60a91d75e9';
