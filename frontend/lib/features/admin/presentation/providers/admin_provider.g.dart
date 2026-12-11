// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(adminRepository)
final adminRepositoryProvider = AdminRepositoryProvider._();

final class AdminRepositoryProvider
    extends
        $FunctionalProvider<AdminRepository, AdminRepository, AdminRepository>
    with $Provider<AdminRepository> {
  AdminRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminRepositoryHash();

  @$internal
  @override
  $ProviderElement<AdminRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AdminRepository create(Ref ref) {
    return adminRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AdminRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AdminRepository>(value),
    );
  }
}

String _$adminRepositoryHash() => r'1ec4ea352cf99d5ec926cd042a847b68d15efe35';

@ProviderFor(adminStats)
final adminStatsProvider = AdminStatsProvider._();

final class AdminStatsProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<String, dynamic>>,
          Map<String, dynamic>,
          FutureOr<Map<String, dynamic>>
        >
    with
        $FutureModifier<Map<String, dynamic>>,
        $FutureProvider<Map<String, dynamic>> {
  AdminStatsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminStatsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminStatsHash();

  @$internal
  @override
  $FutureProviderElement<Map<String, dynamic>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<Map<String, dynamic>> create(Ref ref) {
    return adminStats(ref);
  }
}

String _$adminStatsHash() => r'73d948374fa8be7af98d4cfc1d12801936cbc024';

/// The search applied on the server to every admin list; blank lists all.

@ProviderFor(AdminSearch)
final adminSearchProvider = AdminSearchProvider._();

/// The search applied on the server to every admin list; blank lists all.
final class AdminSearchProvider extends $NotifierProvider<AdminSearch, String> {
  /// The search applied on the server to every admin list; blank lists all.
  AdminSearchProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminSearchProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminSearchHash();

  @$internal
  @override
  AdminSearch create() => AdminSearch();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$adminSearchHash() => r'0aefea6f34f9a83b58f2f72732cea7e5fc15e3e1';

/// The search applied on the server to every admin list; blank lists all.

abstract class _$AdminSearch extends $Notifier<String> {
  String build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String, String>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String, String>,
              String,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The account status the admin user list is narrowed to on the server.

@ProviderFor(AdminUserStatusFilter)
final adminUserStatusFilterProvider = AdminUserStatusFilterProvider._();

/// The account status the admin user list is narrowed to on the server.
final class AdminUserStatusFilterProvider
    extends $NotifierProvider<AdminUserStatusFilter, AdminUserStatus> {
  /// The account status the admin user list is narrowed to on the server.
  AdminUserStatusFilterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminUserStatusFilterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminUserStatusFilterHash();

  @$internal
  @override
  AdminUserStatusFilter create() => AdminUserStatusFilter();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AdminUserStatus value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AdminUserStatus>(value),
    );
  }
}

String _$adminUserStatusFilterHash() =>
    r'43539bbe1b7e09f99ff99d242b73eeaf53058dee';

/// The account status the admin user list is narrowed to on the server.

abstract class _$AdminUserStatusFilter extends $Notifier<AdminUserStatus> {
  AdminUserStatus build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AdminUserStatus, AdminUserStatus>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AdminUserStatus, AdminUserStatus>,
              AdminUserStatus,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Every account matching the admin search and status, a page at a time.

@ProviderFor(AdminUsers)
final adminUsersProvider = AdminUsersProvider._();

/// Every account matching the admin search and status, a page at a time.
final class AdminUsersProvider
    extends $AsyncNotifierProvider<AdminUsers, PagedList<UserModel>> {
  /// Every account matching the admin search and status, a page at a time.
  AdminUsersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminUsersProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminUsersHash();

  @$internal
  @override
  AdminUsers create() => AdminUsers();
}

String _$adminUsersHash() => r'18e8cfed88323cd77743842e6362a890aa6fa3a7';

/// Every account matching the admin search and status, a page at a time.

abstract class _$AdminUsers extends $AsyncNotifier<PagedList<UserModel>> {
  FutureOr<PagedList<UserModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<PagedList<UserModel>>, PagedList<UserModel>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedList<UserModel>>,
                PagedList<UserModel>
              >,
              AsyncValue<PagedList<UserModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Every product matching the admin search, a page at a time.

@ProviderFor(AdminProducts)
final adminProductsProvider = AdminProductsProvider._();

/// Every product matching the admin search, a page at a time.
final class AdminProductsProvider
    extends $AsyncNotifierProvider<AdminProducts, PagedList<ProductModel>> {
  /// Every product matching the admin search, a page at a time.
  AdminProductsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminProductsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminProductsHash();

  @$internal
  @override
  AdminProducts create() => AdminProducts();
}

String _$adminProductsHash() => r'69bcae6823f3995ec2ad8f2986dc99080072782f';

/// Every product matching the admin search, a page at a time.

abstract class _$AdminProducts extends $AsyncNotifier<PagedList<ProductModel>> {
  FutureOr<PagedList<ProductModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PagedList<ProductModel>>,
              PagedList<ProductModel>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedList<ProductModel>>,
                PagedList<ProductModel>
              >,
              AsyncValue<PagedList<ProductModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Every order matching the admin search, a page at a time.

@ProviderFor(AdminOrders)
final adminOrdersProvider = AdminOrdersProvider._();

/// Every order matching the admin search, a page at a time.
final class AdminOrdersProvider
    extends $AsyncNotifierProvider<AdminOrders, PagedList<OrderModel>> {
  /// Every order matching the admin search, a page at a time.
  AdminOrdersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminOrdersProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminOrdersHash();

  @$internal
  @override
  AdminOrders create() => AdminOrders();
}

String _$adminOrdersHash() => r'32c63848ac824eb1e31674d3e90149ac2ef705cc';

/// Every order matching the admin search, a page at a time.

abstract class _$AdminOrders extends $AsyncNotifier<PagedList<OrderModel>> {
  FutureOr<PagedList<OrderModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<PagedList<OrderModel>>, PagedList<OrderModel>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedList<OrderModel>>,
                PagedList<OrderModel>
              >,
              AsyncValue<PagedList<OrderModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(AdminMutation)
final adminMutationProvider = AdminMutationProvider._();

final class AdminMutationProvider
    extends $NotifierProvider<AdminMutation, AdminMutationState> {
  AdminMutationProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminMutationProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminMutationHash();

  @$internal
  @override
  AdminMutation create() => AdminMutation();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AdminMutationState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AdminMutationState>(value),
    );
  }
}

String _$adminMutationHash() => r'a06d6ac6851f84b43cfb43ed5019d0743d77fb59';

abstract class _$AdminMutation extends $Notifier<AdminMutationState> {
  AdminMutationState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AdminMutationState, AdminMutationState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AdminMutationState, AdminMutationState>,
              AdminMutationState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The ticket status the support queue is narrowed to on the server.

@ProviderFor(AdminTicketStatusFilter)
final adminTicketStatusFilterProvider = AdminTicketStatusFilterProvider._();

/// The ticket status the support queue is narrowed to on the server.
final class AdminTicketStatusFilterProvider
    extends $NotifierProvider<AdminTicketStatusFilter, AdminTicketFilter> {
  /// The ticket status the support queue is narrowed to on the server.
  AdminTicketStatusFilterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminTicketStatusFilterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminTicketStatusFilterHash();

  @$internal
  @override
  AdminTicketStatusFilter create() => AdminTicketStatusFilter();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AdminTicketFilter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AdminTicketFilter>(value),
    );
  }
}

String _$adminTicketStatusFilterHash() =>
    r'78dc3b31f922bc0572d534d38614a6d23bf1ea6a';

/// The ticket status the support queue is narrowed to on the server.

abstract class _$AdminTicketStatusFilter extends $Notifier<AdminTicketFilter> {
  AdminTicketFilter build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AdminTicketFilter, AdminTicketFilter>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AdminTicketFilter, AdminTicketFilter>,
              AdminTicketFilter,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The refund status the refund queue is narrowed to on the server.

@ProviderFor(AdminRefundStatusFilter)
final adminRefundStatusFilterProvider = AdminRefundStatusFilterProvider._();

/// The refund status the refund queue is narrowed to on the server.
final class AdminRefundStatusFilterProvider
    extends $NotifierProvider<AdminRefundStatusFilter, AdminRefundFilter> {
  /// The refund status the refund queue is narrowed to on the server.
  AdminRefundStatusFilterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminRefundStatusFilterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminRefundStatusFilterHash();

  @$internal
  @override
  AdminRefundStatusFilter create() => AdminRefundStatusFilter();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AdminRefundFilter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AdminRefundFilter>(value),
    );
  }
}

String _$adminRefundStatusFilterHash() =>
    r'4ee769c63061487ad81bbd600a70fa9119f392d9';

/// The refund status the refund queue is narrowed to on the server.

abstract class _$AdminRefundStatusFilter extends $Notifier<AdminRefundFilter> {
  AdminRefundFilter build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AdminRefundFilter, AdminRefundFilter>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AdminRefundFilter, AdminRefundFilter>,
              AdminRefundFilter,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The report status the report queue shows.

@ProviderFor(AdminReportStatusFilter)
final adminReportStatusFilterProvider = AdminReportStatusFilterProvider._();

/// The report status the report queue shows.
final class AdminReportStatusFilterProvider
    extends $NotifierProvider<AdminReportStatusFilter, AdminReportFilter> {
  /// The report status the report queue shows.
  AdminReportStatusFilterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminReportStatusFilterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminReportStatusFilterHash();

  @$internal
  @override
  AdminReportStatusFilter create() => AdminReportStatusFilter();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AdminReportFilter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AdminReportFilter>(value),
    );
  }
}

String _$adminReportStatusFilterHash() =>
    r'6324b06f2dd3b9a60e4c51c1ddc18806ee15770d';

/// The report status the report queue shows.

abstract class _$AdminReportStatusFilter extends $Notifier<AdminReportFilter> {
  AdminReportFilter build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AdminReportFilter, AdminReportFilter>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AdminReportFilter, AdminReportFilter>,
              AdminReportFilter,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The status the flash sale list is narrowed to on the server.

@ProviderFor(AdminFlashSaleStatusFilter)
final adminFlashSaleStatusFilterProvider =
    AdminFlashSaleStatusFilterProvider._();

/// The status the flash sale list is narrowed to on the server.
final class AdminFlashSaleStatusFilterProvider
    extends
        $NotifierProvider<AdminFlashSaleStatusFilter, AdminFlashSaleFilter> {
  /// The status the flash sale list is narrowed to on the server.
  AdminFlashSaleStatusFilterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminFlashSaleStatusFilterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminFlashSaleStatusFilterHash();

  @$internal
  @override
  AdminFlashSaleStatusFilter create() => AdminFlashSaleStatusFilter();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AdminFlashSaleFilter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AdminFlashSaleFilter>(value),
    );
  }
}

String _$adminFlashSaleStatusFilterHash() =>
    r'5b59b5a277cef39862f533399c098422f618434b';

/// The status the flash sale list is narrowed to on the server.

abstract class _$AdminFlashSaleStatusFilter
    extends $Notifier<AdminFlashSaleFilter> {
  AdminFlashSaleFilter build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AdminFlashSaleFilter, AdminFlashSaleFilter>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AdminFlashSaleFilter, AdminFlashSaleFilter>,
              AdminFlashSaleFilter,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Support tickets with the chosen status, a page at a time.

@ProviderFor(AdminSupportTickets)
final adminSupportTicketsProvider = AdminSupportTicketsProvider._();

/// Support tickets with the chosen status, a page at a time.
final class AdminSupportTicketsProvider
    extends
        $AsyncNotifierProvider<
          AdminSupportTickets,
          PagedList<SupportTicketModel>
        > {
  /// Support tickets with the chosen status, a page at a time.
  AdminSupportTicketsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminSupportTicketsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminSupportTicketsHash();

  @$internal
  @override
  AdminSupportTickets create() => AdminSupportTickets();
}

String _$adminSupportTicketsHash() =>
    r'e6094e8e4302179aa5e3a12b6ff169fee81fbf20';

/// Support tickets with the chosen status, a page at a time.

abstract class _$AdminSupportTickets
    extends $AsyncNotifier<PagedList<SupportTicketModel>> {
  FutureOr<PagedList<SupportTicketModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PagedList<SupportTicketModel>>,
              PagedList<SupportTicketModel>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedList<SupportTicketModel>>,
                PagedList<SupportTicketModel>
              >,
              AsyncValue<PagedList<SupportTicketModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Refund requests with the chosen status, a page at a time.

@ProviderFor(AdminRefunds)
final adminRefundsProvider = AdminRefundsProvider._();

/// Refund requests with the chosen status, a page at a time.
final class AdminRefundsProvider
    extends
        $AsyncNotifierProvider<AdminRefunds, PagedList<RefundRequestModel>> {
  /// Refund requests with the chosen status, a page at a time.
  AdminRefundsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminRefundsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminRefundsHash();

  @$internal
  @override
  AdminRefunds create() => AdminRefunds();
}

String _$adminRefundsHash() => r'77695813315aff3406b02cfb8044cd04044cba1f';

/// Refund requests with the chosen status, a page at a time.

abstract class _$AdminRefunds
    extends $AsyncNotifier<PagedList<RefundRequestModel>> {
  FutureOr<PagedList<RefundRequestModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PagedList<RefundRequestModel>>,
              PagedList<RefundRequestModel>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedList<RefundRequestModel>>,
                PagedList<RefundRequestModel>
              >,
              AsyncValue<PagedList<RefundRequestModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Product questions matching the admin search, a page at a time.

@ProviderFor(AdminQuestions)
final adminQuestionsProvider = AdminQuestionsProvider._();

/// Product questions matching the admin search, a page at a time.
final class AdminQuestionsProvider
    extends
        $AsyncNotifierProvider<
          AdminQuestions,
          PagedList<ProductQuestionModel>
        > {
  /// Product questions matching the admin search, a page at a time.
  AdminQuestionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminQuestionsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminQuestionsHash();

  @$internal
  @override
  AdminQuestions create() => AdminQuestions();
}

String _$adminQuestionsHash() => r'3c8cd3960e613a589fc7bb775b670abcc2526e4c';

/// Product questions matching the admin search, a page at a time.

abstract class _$AdminQuestions
    extends $AsyncNotifier<PagedList<ProductQuestionModel>> {
  FutureOr<PagedList<ProductQuestionModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PagedList<ProductQuestionModel>>,
              PagedList<ProductQuestionModel>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedList<ProductQuestionModel>>,
                PagedList<ProductQuestionModel>
              >,
              AsyncValue<PagedList<ProductQuestionModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Reported reviews and questions with the chosen status, most reported first.

@ProviderFor(AdminReports)
final adminReportsProvider = AdminReportsProvider._();

/// Reported reviews and questions with the chosen status, most reported first.
final class AdminReportsProvider
    extends
        $AsyncNotifierProvider<AdminReports, PagedList<ReportedContentModel>> {
  /// Reported reviews and questions with the chosen status, most reported first.
  AdminReportsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminReportsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminReportsHash();

  @$internal
  @override
  AdminReports create() => AdminReports();
}

String _$adminReportsHash() => r'9c3fe7e9349ce0511f3d8721125a1675236fc560';

/// Reported reviews and questions with the chosen status, most reported first.

abstract class _$AdminReports
    extends $AsyncNotifier<PagedList<ReportedContentModel>> {
  FutureOr<PagedList<ReportedContentModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PagedList<ReportedContentModel>>,
              PagedList<ReportedContentModel>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedList<ReportedContentModel>>,
                PagedList<ReportedContentModel>
              >,
              AsyncValue<PagedList<ReportedContentModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Which returns the admin Returns tab shows.

@ProviderFor(AdminReturnStatusFilter)
final adminReturnStatusFilterProvider = AdminReturnStatusFilterProvider._();

/// Which returns the admin Returns tab shows.
final class AdminReturnStatusFilterProvider
    extends $NotifierProvider<AdminReturnStatusFilter, AdminReturnFilter> {
  /// Which returns the admin Returns tab shows.
  AdminReturnStatusFilterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminReturnStatusFilterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminReturnStatusFilterHash();

  @$internal
  @override
  AdminReturnStatusFilter create() => AdminReturnStatusFilter();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AdminReturnFilter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AdminReturnFilter>(value),
    );
  }
}

String _$adminReturnStatusFilterHash() =>
    r'cbab8b2ababd1c6827f09310f1660760da93cd03';

/// Which returns the admin Returns tab shows.

abstract class _$AdminReturnStatusFilter extends $Notifier<AdminReturnFilter> {
  AdminReturnFilter build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AdminReturnFilter, AdminReturnFilter>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AdminReturnFilter, AdminReturnFilter>,
              AdminReturnFilter,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Every shop's returns with the chosen status, a page at a time.

@ProviderFor(AdminReturns)
final adminReturnsProvider = AdminReturnsProvider._();

/// Every shop's returns with the chosen status, a page at a time.
final class AdminReturnsProvider
    extends
        $AsyncNotifierProvider<AdminReturns, PagedList<ReturnRequestModel>> {
  /// Every shop's returns with the chosen status, a page at a time.
  AdminReturnsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminReturnsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminReturnsHash();

  @$internal
  @override
  AdminReturns create() => AdminReturns();
}

String _$adminReturnsHash() => r'7aa4915ff90165b60d6dbb711ee5ac621d344101';

/// Every shop's returns with the chosen status, a page at a time.

abstract class _$AdminReturns
    extends $AsyncNotifier<PagedList<ReturnRequestModel>> {
  FutureOr<PagedList<ReturnRequestModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PagedList<ReturnRequestModel>>,
              PagedList<ReturnRequestModel>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedList<ReturnRequestModel>>,
                PagedList<ReturnRequestModel>
              >,
              AsyncValue<PagedList<ReturnRequestModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Every seller's flash sales with the chosen status, a page at a time.

@ProviderFor(AdminFlashSales)
final adminFlashSalesProvider = AdminFlashSalesProvider._();

/// Every seller's flash sales with the chosen status, a page at a time.
final class AdminFlashSalesProvider
    extends $AsyncNotifierProvider<AdminFlashSales, PagedList<FlashSaleModel>> {
  /// Every seller's flash sales with the chosen status, a page at a time.
  AdminFlashSalesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminFlashSalesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminFlashSalesHash();

  @$internal
  @override
  AdminFlashSales create() => AdminFlashSales();
}

String _$adminFlashSalesHash() => r'4a11400c1775283c0f005bafca7134f470da8266';

/// Every seller's flash sales with the chosen status, a page at a time.

abstract class _$AdminFlashSales
    extends $AsyncNotifier<PagedList<FlashSaleModel>> {
  FutureOr<PagedList<FlashSaleModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PagedList<FlashSaleModel>>,
              PagedList<FlashSaleModel>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedList<FlashSaleModel>>,
                PagedList<FlashSaleModel>
              >,
              AsyncValue<PagedList<FlashSaleModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Support, refund, question and flash sale actions. One runs at a time;
/// each refreshes its list and bumps a serial the tabs listen to.

@ProviderFor(AdminModeration)
final adminModerationProvider = AdminModerationProvider._();

/// Support, refund, question and flash sale actions. One runs at a time;
/// each refreshes its list and bumps a serial the tabs listen to.
final class AdminModerationProvider
    extends $NotifierProvider<AdminModeration, AdminModerationState> {
  /// Support, refund, question and flash sale actions. One runs at a time;
  /// each refreshes its list and bumps a serial the tabs listen to.
  AdminModerationProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminModerationProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminModerationHash();

  @$internal
  @override
  AdminModeration create() => AdminModeration();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AdminModerationState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AdminModerationState>(value),
    );
  }
}

String _$adminModerationHash() => r'b141e8902c3ba3293de2bb74a623faf9a7ede6bd';

/// Support, refund, question and flash sale actions. One runs at a time;
/// each refreshes its list and bumps a serial the tabs listen to.

abstract class _$AdminModeration extends $Notifier<AdminModerationState> {
  AdminModerationState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AdminModerationState, AdminModerationState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AdminModerationState, AdminModerationState>,
              AdminModerationState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
