// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'send_compose_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(SendComposeNotifier)
final sendComposeProvider = SendComposeNotifierProvider._();

final class SendComposeNotifierProvider
    extends $NotifierProvider<SendComposeNotifier, SendComposeState> {
  SendComposeNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sendComposeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sendComposeNotifierHash();

  @$internal
  @override
  SendComposeNotifier create() => SendComposeNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SendComposeState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SendComposeState>(value),
    );
  }
}

String _$sendComposeNotifierHash() =>
    r'8d73ee12b938c3747a6414e35cf4efd413620baa';

abstract class _$SendComposeNotifier extends $Notifier<SendComposeState> {
  SendComposeState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SendComposeState, SendComposeState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SendComposeState, SendComposeState>,
              SendComposeState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
