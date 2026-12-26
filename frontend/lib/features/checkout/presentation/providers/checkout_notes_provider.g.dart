// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'checkout_notes_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The notes typed on the checkout screen, by seller id. The screen keeps
/// them: the list unbuilds a field that scrolls away.

@ProviderFor(CheckoutNotes)
final checkoutNotesProvider = CheckoutNotesProvider._();

/// The notes typed on the checkout screen, by seller id. The screen keeps
/// them: the list unbuilds a field that scrolls away.
final class CheckoutNotesProvider
    extends $NotifierProvider<CheckoutNotes, Map<String, String>> {
  /// The notes typed on the checkout screen, by seller id. The screen keeps
  /// them: the list unbuilds a field that scrolls away.
  CheckoutNotesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'checkoutNotesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$checkoutNotesHash();

  @$internal
  @override
  CheckoutNotes create() => CheckoutNotes();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, String>>(value),
    );
  }
}

String _$checkoutNotesHash() => r'cdfc9a4016450f8677c6cdc158168e48fbaf5b1a';

/// The notes typed on the checkout screen, by seller id. The screen keeps
/// them: the list unbuilds a field that scrolls away.

abstract class _$CheckoutNotes extends $Notifier<Map<String, String>> {
  Map<String, String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Map<String, String>, Map<String, String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Map<String, String>, Map<String, String>>,
              Map<String, String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
