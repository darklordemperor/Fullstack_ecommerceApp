// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_shown.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the app is on screen, rather than behind another one.

@ProviderFor(AppShown)
final appShownProvider = AppShownProvider._();

/// Whether the app is on screen, rather than behind another one.
final class AppShownProvider extends $NotifierProvider<AppShown, bool> {
  /// Whether the app is on screen, rather than behind another one.
  AppShownProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appShownProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appShownHash();

  @$internal
  @override
  AppShown create() => AppShown();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$appShownHash() => r'fa2ff064c56c4fab1caa404166017d57c03200f1';

/// Whether the app is on screen, rather than behind another one.

abstract class _$AppShown extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
