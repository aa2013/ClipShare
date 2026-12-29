// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'model_resource_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 全局唯一的模型资源服务实例。

@ProviderFor(modelResourceService)
final modelResourceServiceProvider = ModelResourceServiceProvider._();

/// 全局唯一的模型资源服务实例。

final class ModelResourceServiceProvider
    extends
        $FunctionalProvider<
          ModelResourceService,
          ModelResourceService,
          ModelResourceService
        >
    with $Provider<ModelResourceService> {
  /// 全局唯一的模型资源服务实例。
  ModelResourceServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'modelResourceServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$modelResourceServiceHash();

  @$internal
  @override
  $ProviderElement<ModelResourceService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ModelResourceService create(Ref ref) {
    return modelResourceService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ModelResourceService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ModelResourceService>(value),
    );
  }
}

String _$modelResourceServiceHash() =>
    r'c27419140c1611615c21f403611ef592b75de531';

/// 指定模型资源的当前安装状态。

@ProviderFor(modelResourceStatus)
final modelResourceStatusProvider = ModelResourceStatusFamily._();

/// 指定模型资源的当前安装状态。

final class ModelResourceStatusProvider
    extends
        $FunctionalProvider<
          AsyncValue<ModelResourceStatus>,
          ModelResourceStatus,
          FutureOr<ModelResourceStatus>
        >
    with
        $FutureModifier<ModelResourceStatus>,
        $FutureProvider<ModelResourceStatus> {
  /// 指定模型资源的当前安装状态。
  ModelResourceStatusProvider._({
    required ModelResourceStatusFamily super.from,
    required ModelResourceId super.argument,
  }) : super(
         retry: null,
         name: r'modelResourceStatusProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$modelResourceStatusHash();

  @override
  String toString() {
    return r'modelResourceStatusProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ModelResourceStatus> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ModelResourceStatus> create(Ref ref) {
    final argument = this.argument as ModelResourceId;
    return modelResourceStatus(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ModelResourceStatusProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$modelResourceStatusHash() =>
    r'0c7e820e3b74bf69bc5ae4cbdcfa45ebeea48e3e';

/// 指定模型资源的当前安装状态。

final class ModelResourceStatusFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<ModelResourceStatus>,
          ModelResourceId
        > {
  ModelResourceStatusFamily._()
    : super(
        retry: null,
        name: r'modelResourceStatusProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// 指定模型资源的当前安装状态。

  ModelResourceStatusProvider call(ModelResourceId resource) =>
      ModelResourceStatusProvider._(argument: resource, from: this);

  @override
  String toString() => r'modelResourceStatusProvider';
}
