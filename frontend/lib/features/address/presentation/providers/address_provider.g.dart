// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'address_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(addressRepository)
final addressRepositoryProvider = AddressRepositoryProvider._();

final class AddressRepositoryProvider
    extends
        $FunctionalProvider<
          AddressRepository,
          AddressRepository,
          AddressRepository
        >
    with $Provider<AddressRepository> {
  AddressRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'addressRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$addressRepositoryHash();

  @$internal
  @override
  $ProviderElement<AddressRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AddressRepository create(Ref ref) {
    return addressRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AddressRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AddressRepository>(value),
    );
  }
}

String _$addressRepositoryHash() => r'03e5d41ffea583f22bec098cfe35bb12a49a2724';

/// The signed-in customer's address book, default first. Mutations replace
/// the state with the server's list so ordering and the single default always
/// match the API. Errors are rethrown for the calling form or sheet to show.

@ProviderFor(AddressBook)
final addressBookProvider = AddressBookProvider._();

/// The signed-in customer's address book, default first. Mutations replace
/// the state with the server's list so ordering and the single default always
/// match the API. Errors are rethrown for the calling form or sheet to show.
final class AddressBookProvider
    extends $AsyncNotifierProvider<AddressBook, List<AddressModel>> {
  /// The signed-in customer's address book, default first. Mutations replace
  /// the state with the server's list so ordering and the single default always
  /// match the API. Errors are rethrown for the calling form or sheet to show.
  AddressBookProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'addressBookProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$addressBookHash();

  @$internal
  @override
  AddressBook create() => AddressBook();
}

String _$addressBookHash() => r'c4293aa8eb7dcde5b1f4a2996877997cc7248e13';

/// The signed-in customer's address book, default first. Mutations replace
/// the state with the server's list so ordering and the single default always
/// match the API. Errors are rethrown for the calling form or sheet to show.

abstract class _$AddressBook extends $AsyncNotifier<List<AddressModel>> {
  FutureOr<List<AddressModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<List<AddressModel>>, List<AddressModel>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<AddressModel>>, List<AddressModel>>,
              AsyncValue<List<AddressModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// One loaded entry by id, so widgets can take an id and rebuild only when
/// that entry changes. Null while loading or after the entry was deleted.

@ProviderFor(addressById)
final addressByIdProvider = AddressByIdFamily._();

/// One loaded entry by id, so widgets can take an id and rebuild only when
/// that entry changes. Null while loading or after the entry was deleted.

final class AddressByIdProvider
    extends $FunctionalProvider<AddressModel?, AddressModel?, AddressModel?>
    with $Provider<AddressModel?> {
  /// One loaded entry by id, so widgets can take an id and rebuild only when
  /// that entry changes. Null while loading or after the entry was deleted.
  AddressByIdProvider._({
    required AddressByIdFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'addressByIdProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$addressByIdHash();

  @override
  String toString() {
    return r'addressByIdProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<AddressModel?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AddressModel? create(Ref ref) {
    final argument = this.argument as String;
    return addressById(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AddressModel? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AddressModel?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AddressByIdProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$addressByIdHash() => r'94bee6160be64c15863b8046d3454d0cf20c64f2';

/// One loaded entry by id, so widgets can take an id and rebuild only when
/// that entry changes. Null while loading or after the entry was deleted.

final class AddressByIdFamily extends $Family
    with $FunctionalFamilyOverride<AddressModel?, String> {
  AddressByIdFamily._()
    : super(
        retry: null,
        name: r'addressByIdProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One loaded entry by id, so widgets can take an id and rebuild only when
  /// that entry changes. Null while loading or after the entry was deleted.

  AddressByIdProvider call(String id) =>
      AddressByIdProvider._(argument: id, from: this);

  @override
  String toString() => r'addressByIdProvider';
}

/// The entry chosen on the checkout screen; null means "use the default".
/// It lives only as long as the checkout screen watches it.

@ProviderFor(CheckoutAddressSelection)
final checkoutAddressSelectionProvider = CheckoutAddressSelectionProvider._();

/// The entry chosen on the checkout screen; null means "use the default".
/// It lives only as long as the checkout screen watches it.
final class CheckoutAddressSelectionProvider
    extends $NotifierProvider<CheckoutAddressSelection, String?> {
  /// The entry chosen on the checkout screen; null means "use the default".
  /// It lives only as long as the checkout screen watches it.
  CheckoutAddressSelectionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'checkoutAddressSelectionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$checkoutAddressSelectionHash();

  @$internal
  @override
  CheckoutAddressSelection create() => CheckoutAddressSelection();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$checkoutAddressSelectionHash() =>
    r'337845ab092a4b04e02efb9f4fd1ab5b1da3ca11';

/// The entry chosen on the checkout screen; null means "use the default".
/// It lives only as long as the checkout screen watches it.

abstract class _$CheckoutAddressSelection extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The book entry checkout delivers to; null while the book is loading or
/// when it is empty. The checkout screen watches this, which keeps both the
/// book and the choice alive while the "Deliver to" card is scrolled away.

@ProviderFor(checkoutAddress)
final checkoutAddressProvider = CheckoutAddressProvider._();

/// The book entry checkout delivers to; null while the book is loading or
/// when it is empty. The checkout screen watches this, which keeps both the
/// book and the choice alive while the "Deliver to" card is scrolled away.

final class CheckoutAddressProvider
    extends $FunctionalProvider<AddressModel?, AddressModel?, AddressModel?>
    with $Provider<AddressModel?> {
  /// The book entry checkout delivers to; null while the book is loading or
  /// when it is empty. The checkout screen watches this, which keeps both the
  /// book and the choice alive while the "Deliver to" card is scrolled away.
  CheckoutAddressProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'checkoutAddressProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$checkoutAddressHash();

  @$internal
  @override
  $ProviderElement<AddressModel?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AddressModel? create(Ref ref) {
    return checkoutAddress(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AddressModel? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AddressModel?>(value),
    );
  }
}

String _$checkoutAddressHash() => r'7b4b11e46f7f7ba0d91955001077f7b6674b0b3d';
