// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tab_reselect.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The latest reselection of an open tab; null until the first one.

@ProviderFor(TabReselect)
final tabReselectProvider = TabReselectProvider._();

/// The latest reselection of an open tab; null until the first one.
final class TabReselectProvider
    extends $NotifierProvider<TabReselect, TabReselection?> {
  /// The latest reselection of an open tab; null until the first one.
  TabReselectProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tabReselectProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tabReselectHash();

  @$internal
  @override
  TabReselect create() => TabReselect();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TabReselection? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TabReselection?>(value),
    );
  }
}

String _$tabReselectHash() => r'3b5446aa31edb1e761df4487db1a095cbf8d5c43';

/// The latest reselection of an open tab; null until the first one.

abstract class _$TabReselect extends $Notifier<TabReselection?> {
  TabReselection? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<TabReselection?, TabReselection?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<TabReselection?, TabReselection?>,
              TabReselection?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
