import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/address/data/repositories/address_repository_impl.dart';
import 'package:ecommerce_frontend/features/address/domain/entities/address_model.dart';
import 'package:ecommerce_frontend/features/address/domain/repositories/address_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'address_provider.g.dart';

@riverpod
AddressRepository addressRepository(Ref ref) {
  return AddressRepositoryImpl(ref.watch(dioProvider));
}

/// The signed-in customer's address book, default first. Mutations replace
/// the state with the server's list so ordering and the single default always
/// match the API. Errors are rethrown for the calling form or sheet to show.
@riverpod
class AddressBook extends _$AddressBook {
  @override
  Future<List<AddressModel>> build() {
    ref.watch(sessionEpochProvider);
    return ref.read(addressRepositoryProvider).list();
  }

  Future<AddressModel> create(AddressDraft draft) async {
    final repository = ref.read(addressRepositoryProvider);
    final created = await repository.create(draft);
    await _reload();
    return created;
  }

  Future<AddressModel> save(String id, AddressDraft draft) async {
    final repository = ref.read(addressRepositoryProvider);
    final updated = await repository.update(id, draft);
    await _reload();
    return updated;
  }

  Future<void> delete(String id) async {
    final repository = ref.read(addressRepositoryProvider);
    final book = await repository.delete(id);
    if (ref.mounted) state = AsyncData(book);
  }

  Future<void> makeDefault(String id) async {
    final repository = ref.read(addressRepositoryProvider);
    final book = await repository.setDefault(id);
    if (ref.mounted) state = AsyncData(book);
  }

  Future<void> _reload() async {
    final repository = ref.read(addressRepositoryProvider);
    final book = await repository.list();
    if (ref.mounted) state = AsyncData(book);
  }
}

/// One loaded entry by id, so widgets can take an id and rebuild only when
/// that entry changes. Null while loading or after the entry was deleted.
@riverpod
AddressModel? addressById(Ref ref, String id) {
  final book = ref.watch(addressBookProvider).value ?? const <AddressModel>[];
  for (final address in book) {
    if (address.id == id) return address;
  }
  return null;
}

/// The entry chosen on the checkout screen; null means "use the default".
/// It lives only as long as the checkout screen watches it.
@riverpod
class CheckoutAddressSelection extends _$CheckoutAddressSelection {
  @override
  String? build() => null;

  void select(String id) => state = id;
}

/// The book entry checkout delivers to; null while the book is loading or
/// when it is empty. The checkout screen watches this, which keeps both the
/// book and the choice alive while the "Deliver to" card is scrolled away.
@riverpod
AddressModel? checkoutAddress(Ref ref) {
  final book = ref.watch(addressBookProvider).value;
  if (book == null) return null;
  return resolveCheckoutAddress(book, ref.watch(checkoutAddressSelectionProvider));
}

/// The entry checkout will deliver to: the chosen one while it still exists,
/// else the default, else null for an empty book.
AddressModel? resolveCheckoutAddress(List<AddressModel> book, String? selectedId) {
  if (book.isEmpty) return null;
  for (final address in book) {
    if (address.id == selectedId) return address;
  }
  for (final address in book) {
    if (address.isDefault) return address;
  }
  return book.first;
}
