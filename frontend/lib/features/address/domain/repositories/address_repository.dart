import 'package:ecommerce_frontend/features/address/domain/entities/address_model.dart';

/// Address-book data access. Lists come back default-first.
abstract interface class AddressRepository {
  Future<List<AddressModel>> list();
  Future<AddressModel> create(AddressDraft draft);
  Future<AddressModel> update(String id, AddressDraft draft);

  /// Returns the remaining entries.
  Future<List<AddressModel>> delete(String id);

  /// Returns the updated book.
  Future<List<AddressModel>> setDefault(String id);
}
