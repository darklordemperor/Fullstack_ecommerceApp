import { HttpErrorResponse } from '@angular/common/http';
import { DestroyRef, Injectable, computed, inject, signal } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { Observable, Subscription, catchError, forkJoin, map, of } from 'rxjs';

import { apiErrorMessage } from '../../../core/http/api-error-message';
import type { UserModel } from '../../../shared/domain/user.model';
import { AdminApiService } from '../data-access/admin-api.service';
import type {
  ContentReportReason,
  AdminAuditLogModel,
  AdminOperationsSummary,
  AdminOrderModel,
  AdminProductQuestionModel,
  AdminFlashSaleFilter,
  AdminFlashSaleModel,
  AdminStats,
  AdminUserStatus,
  AdminStockReservationModel,
  CouponDraft,
  CouponModel,
  CouponRedemptionModel,
  AdminAccessLevel,
  AdminOutboxEventModel,
  ReservationReconcileOutcome,
  CreateAdminAccountDraft,
  PageMeta,
  ProductModel,
  RefundRequestModel,
  SupportTicketModel,
} from '../domain/admin.models';

/** How long typing pauses before the admin lists are searched on the server. */
export const ADMIN_SEARCH_DEBOUNCE_MS = 350;
/** Longest search the API accepts for an admin list. */
export const ADMIN_SEARCH_MAX_LENGTH = 100;

@Injectable()
export class AdminDashboardStore {
  private readonly api = inject(AdminApiService);
  private readonly destroyRef = inject(DestroyRef);
  private readonly openedTabs = new Set<string>();
  private searchTimer: ReturnType<typeof setTimeout> | undefined;
  private userRequest: Subscription | undefined;
  private productRequest: Subscription | undefined;

  constructor() {
    this.destroyRef.onDestroy(() => clearTimeout(this.searchTimer));
  }

  readonly loading = signal(false);
  readonly actionLoading = signal('');
  readonly error = signal('');
  readonly sectionErrors = signal<Record<string, string>>({});
  /** The text in the search box. */
  readonly search = signal('');
  /** The search the user and product lists were last loaded with. */
  readonly appliedSearch = signal('');
  /** The status the user list was last loaded with; the server applies it. */
  readonly userFilter = signal<AdminUserStatus>('all');

  readonly stats = signal<AdminStats>({
    total_users: 0,
    total_products: 0,
    total_orders: 0,
    total_revenue: 0,
  });
  readonly users = signal<UserModel[]>([]);
  readonly products = signal<ProductModel[]>([]);
  readonly userMeta = signal<PageMeta>(this.emptyMeta());
  readonly productMeta = signal<PageMeta>(this.emptyMeta());
  readonly coupons = signal<CouponModel[]>([]);
  readonly couponMeta = signal<PageMeta>(this.emptyMeta());
  readonly supportTickets = signal<SupportTicketModel[]>([]);
  // Product question moderation has its own search, separate from the
  // dashboard's users/products search.
  readonly questions = signal<AdminProductQuestionModel[]>([]);
  readonly questionMeta = signal<PageMeta>(this.emptyMeta());
  readonly questionSearch = signal('');
  private questionRequest?: Subscription;
  readonly flashSales = signal<AdminFlashSaleModel[]>([]);
  readonly flashSaleMeta = signal<PageMeta>(this.emptyMeta());
  readonly flashSaleFilter = signal<AdminFlashSaleFilter>('all');
  private flashSaleRequest?: Subscription;
  readonly refundRequests = signal<RefundRequestModel[]>([]);
  readonly orders = signal<AdminOrderModel[]>([]);
  readonly orderMeta = signal<PageMeta>(this.emptyMeta());
  readonly auditLogs = signal<AdminAuditLogModel[]>([]);
  readonly reservationIssues = signal<AdminStockReservationModel[]>([]);
  readonly reservationIssueMeta = signal<PageMeta>(this.emptyMeta());
  /** Last reconcile outcome per checkout, shown on its reservation rows. */
  readonly reconcileOutcomes = signal<Record<string, ReservationReconcileOutcome>>({});
  readonly deadLetters = signal<AdminOutboxEventModel[]>([]);
  readonly deadLetterMeta = signal<PageMeta>(this.emptyMeta());
  readonly auditReference = signal('');
  readonly operationsSummary = signal<AdminOperationsSummary>(this.emptyOperationsSummary());
  readonly orderStatus = signal('');
  readonly paymentStatus = signal('');
  readonly selectedCoupon = signal<CouponModel | null>(null);
  readonly couponRedemptions = signal<CouponRedemptionModel[]>([]);
  readonly couponRedemptionMeta = signal<PageMeta>(this.emptyMeta());
  readonly redemptionStatus = signal('');
  readonly couponCode = signal('');
  readonly couponDescription = signal('');
  readonly couponType = signal<CouponDraft['discount_type']>('percent');
  readonly couponValue = signal(10);
  readonly couponMaxDiscount = signal(0);
  readonly couponMinSpend = signal(0);
  readonly couponMaxUses = signal(100);
  readonly couponPerUserLimit = signal(1);
  readonly couponBudget = signal(0);
  readonly couponVisibility = signal<CouponDraft['visibility']>('public');
  readonly couponStatus = signal<CouponDraft['status']>('active');
  readonly couponStartsAt = signal(this.dateInputValue(new Date()));
  readonly couponEndsAt = signal(
    this.dateInputValue(new Date(Date.now() + 30 * 24 * 60 * 60 * 1000)),
  );
  readonly newAdminName = signal('');
  readonly newAdminLastname = signal('');
  readonly newAdminEmail = signal('');
  readonly newAdminPassword = signal('');
  /** The admin whose access is being changed; null closes the dialog. */
  readonly accessTarget = signal<UserModel | null>(null);
  readonly accessLevel = signal<AdminAccessLevel>('admin');
  readonly accessReason = signal('');
  readonly accessPassword = signal('');
  readonly accessError = signal('');

  readonly activeUsers = computed(() => this.users().filter((user) => !user.banned).length);
  readonly bannedUsers = computed(() => this.users().filter((user) => user.banned).length);
  readonly sellers = computed(
    () => this.users().filter((user) => user.role.includes('seller')).length,
  );
  readonly lowStockProducts = computed(
    () => this.products().filter((product) => product.stock <= 5).length,
  );
  readonly failedOutbox = computed(
    () => this.operationsSummary().queues.notification_outbox['failed'] ?? 0,
  );
  readonly pendingOutbox = computed(
    () => this.operationsSummary().queues.notification_outbox['pending'] ?? 0,
  );
  readonly deadOutbox = computed(
    () => this.operationsSummary().queues.notification_outbox['dead'] ?? 0,
  );

  reset(): void {
    this.openedTabs.clear();
    this.users.set([]);
    this.products.set([]);
    this.userMeta.set(this.emptyMeta());
    this.productMeta.set(this.emptyMeta());
    this.coupons.set([]);
    this.supportTickets.set([]);
    this.refundRequests.set([]);
    this.orders.set([]);
    this.auditLogs.set([]);
    this.reservationIssues.set([]);
    this.reservationIssueMeta.set(this.emptyMeta());
    this.operationsSummary.set(this.emptyOperationsSummary());
    this.selectedCoupon.set(null);
    this.couponRedemptions.set([]);
    this.sectionErrors.set({});
    clearTimeout(this.searchTimer);
    this.search.set('');
    this.appliedSearch.set('');
    this.userFilter.set('all');
  }

  /** Records the typed search and applies it once typing pauses. */
  setSearch(value: string): void {
    this.search.set(value);
    clearTimeout(this.searchTimer);
    this.searchTimer = setTimeout(() => this.applySearch(value), ADMIN_SEARCH_DEBOUNCE_MS);
  }

  /** Reloads users from their first page with another status. */
  setUserFilter(status: AdminUserStatus): void {
    if (status === this.userFilter()) return;
    this.userFilter.set(status);
    this.loadUsers(1);
  }

  /** Reloads users and products from their first page when the search changed. */
  applySearch(value: string): void {
    clearTimeout(this.searchTimer);
    const next = value.trim();
    if (next === this.appliedSearch()) return;
    this.appliedSearch.set(next);
    this.loadUsers(1);
    this.loadProducts(1);
  }

  /**
   * Reads what a tab shows the first time it opens; until then nobody waits
   * for its lists. The users and products come with the dashboard itself.
   */
  openTab(tab: string): void {
    if ((tab !== 'orders' && tab !== 'operations') || this.openedTabs.has(tab)) return;
    this.openedTabs.add(tab);
    this.run([tab === 'orders' ? this.readOrders() : this.readOperations()]);
  }

  /** Reads the figures, users and products, and the lists of opened tabs. */
  loadDashboard(): void {
    this.error.set('');
    this.sectionErrors.set({});
    const parts = [this.readOverview()];
    if (this.openedTabs.has('orders')) parts.push(this.readOrders());
    if (this.openedTabs.has('operations')) parts.push(this.readOperations());
    this.run(parts);
  }

  private run(parts: Observable<void>[]): void {
    this.loading.set(true);
    forkJoin(parts)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: () => this.loading.set(false),
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to load dashboard.'));
          this.loading.set(false);
        },
      });
  }

  private readOverview(): Observable<void> {
    const noItems = { items: [], meta: this.emptyMeta() };
    return forkJoin({
      userPage: this.recoverSection(
        'Users',
        this.api.users(1, this.appliedSearch(), this.userFilter()),
        noItems,
      ),
      productPage: this.recoverSection(
        'Products',
        this.api.products(1, this.appliedSearch()),
        noItems,
      ),
      operations: this.recoverSection(
        'Operations monitoring',
        this.api.operationsSummary(),
        this.emptyOperationsSummary(),
      ),
    }).pipe(
      map(({ userPage, productPage, operations }) => {
        // While a search or status is applied, the page totals count
        // matches, not every account or product, so the KPIs keep their
        // last full totals.
        const searching = this.appliedSearch() !== '';
        const usersNarrowed = searching || this.userFilter() !== 'all';
        this.stats.set({
          total_users: usersNarrowed ? this.stats().total_users : userPage.meta.total,
          total_products: searching ? this.stats().total_products : productPage.meta.total,
          total_orders: operations.orders.total,
          total_revenue: operations.orders.paid_gmv_satang / 100,
        });
        this.users.set(userPage.items);
        this.userMeta.set(userPage.meta);
        this.products.set(productPage.items);
        this.productMeta.set(productPage.meta);
        this.operationsSummary.set(operations);
      }),
    );
  }

  private readOrders(): Observable<void> {
    return this.recoverSection(
      'Transactions and transport',
      this.api.operationOrders(1, this.orderStatus(), this.paymentStatus()),
      { items: [], meta: this.emptyMeta() },
    ).pipe(
      map((page) => {
        this.orders.set(page.items);
        this.orderMeta.set(page.meta);
      }),
    );
  }

  private readOperations(): Observable<void> {
    const noItems = { items: [], meta: this.emptyMeta() };
    return forkJoin({
      couponPage: this.recoverSection('Coupons', this.api.couponPage(1), noItems),
      supportTickets: this.recoverSection('Support', this.api.supportTickets(), []),
      refundRequests: this.recoverSection('Refunds', this.api.refundRequests(), []),
      auditPage: this.recoverSection('Admin audit', this.api.auditLogs(), noItems),
      reservationPage: this.recoverSection(
        'Inventory reservations',
        this.api.reservationIssues(1),
        noItems,
      ),
    }).pipe(
      map(({ couponPage, supportTickets, refundRequests, auditPage, reservationPage }) => {
        this.coupons.set(couponPage.items);
        this.couponMeta.set(couponPage.meta);
        this.supportTickets.set(supportTickets);
        this.refundRequests.set(refundRequests);
        this.auditLogs.set(auditPage.items);
        this.reservationIssues.set(reservationPage.items);
        this.reservationIssueMeta.set(reservationPage.meta);
      }),
    );
  }

  setUserBanned(user: UserModel, banned: boolean): void {
    this.actionLoading.set(user.id);
    this.api
      .setBanned(user.id, banned)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: () => {
          this.users.update((users) =>
            users.map((item) => (item.id === user.id ? { ...item, banned } : item)),
          );
          this.actionLoading.set('');
          this.loadDashboard();
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to update user.'));
          this.actionLoading.set('');
        },
      });
  }

  deleteProduct(product: ProductModel): void {
    const confirmed = window.confirm(`Delete "${product.name}"?`);
    if (!confirmed) return;

    this.actionLoading.set(product.id);
    this.api
      .deleteProduct(product.id)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: () => {
          this.products.update((products) => products.filter((item) => item.id !== product.id));
          this.actionLoading.set('');
          this.loadDashboard();
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to delete product.'));
          this.actionLoading.set('');
        },
      });
  }

  createCoupon(): void {
    const code = this.couponCode().trim().toUpperCase();
    const description = this.couponDescription().trim();
    if (
      !code ||
      !description ||
      this.couponValue() <= 0 ||
      this.couponMaxUses() < 0 ||
      this.couponPerUserLimit() < 1 ||
      this.couponPerUserLimit() > 10 ||
      this.couponBudget() < 0
    ) {
      this.error.set('Check coupon value, quota, per-user limit, and budget.');
      return;
    }
    const draft: CouponDraft = {
      code,
      description,
      discount_type: this.couponType(),
      discount_value: this.couponValue(),
      max_discount_satang: this.couponMaxDiscount(),
      min_spend_satang: this.couponMinSpend(),
      max_uses: this.couponMaxUses(),
      per_user_limit: this.couponPerUserLimit(),
      budget_satang: this.couponBudget(),
      visibility: this.couponVisibility(),
      status: this.couponStatus(),
      active: this.couponStatus() !== 'draft',
      starts_at: new Date(`${this.couponStartsAt()}T00:00:00Z`).toISOString(),
      ends_at: new Date(`${this.couponEndsAt()}T23:59:59Z`).toISOString(),
    };
    this.actionLoading.set('coupon-create');
    this.api
      .createCoupon(draft)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (coupon) => {
          this.coupons.update((items) => [coupon, ...items]);
          this.couponCode.set('');
          this.couponDescription.set('');
          this.actionLoading.set('');
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to create coupon.'));
          this.actionLoading.set('');
        },
      });
  }

  loadCoupons(page = 1): void {
    this.actionLoading.set('coupons');
    this.api
      .couponPage(page)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (result) => {
          this.coupons.set(result.items);
          this.couponMeta.set(result.meta);
          this.actionLoading.set('');
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to load coupons.'));
          this.actionLoading.set('');
        },
      });
  }

  loadUsers(page = 1): void {
    this.actionLoading.set('users');
    // A newer page or search replaces a request still in flight.
    this.userRequest?.unsubscribe();
    this.userRequest = this.api
      .users(page, this.appliedSearch(), this.userFilter())
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (result) => {
          this.users.set(result.items);
          this.userMeta.set(result.meta);
          this.actionLoading.set('');
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to load users.'));
          this.actionLoading.set('');
        },
      });
  }

  loadProducts(page = 1): void {
    this.actionLoading.set('products');
    this.productRequest?.unsubscribe();
    this.productRequest = this.api
      .products(page, this.appliedSearch())
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (result) => {
          this.products.set(result.items);
          this.productMeta.set(result.meta);
          this.actionLoading.set('');
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to load products.'));
          this.actionLoading.set('');
        },
      });
  }

  loadQuestions(page = 1): void {
    this.actionLoading.set('questions');
    this.questionRequest?.unsubscribe();
    this.questionRequest = this.api
      .questions(page, this.questionSearch())
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (result) => {
          this.questions.set(result.items);
          this.questionMeta.set(result.meta);
          this.actionLoading.set('');
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to load product questions.'));
          this.actionLoading.set('');
        },
      });
  }

  /** Removes a question; the asker is told the reason. */
  deleteQuestion(question: AdminProductQuestionModel, reason: ContentReportReason = 'other'): void {
    const confirmed = window.confirm(`Remove the question "${question.question}"?`);
    if (!confirmed) return;

    this.actionLoading.set(question.id);
    this.api
      .deleteQuestion(question.id, reason)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: () => {
          this.actionLoading.set('');
          this.loadQuestions(this.questionMeta().page);
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to remove the question.'));
          this.actionLoading.set('');
        },
      });
  }

  loadFlashSales(page = 1): void {
    this.actionLoading.set('flash-sales');
    this.flashSaleRequest?.unsubscribe();
    this.flashSaleRequest = this.api
      .flashSales(page, this.flashSaleFilter())
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (result) => {
          this.flashSales.set(result.items);
          this.flashSaleMeta.set(result.meta);
          this.actionLoading.set('');
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to load flash sales.'));
          this.actionLoading.set('');
        },
      });
  }

  cancelFlashSale(sale: AdminFlashSaleModel): void {
    const confirmed = window.confirm(`Cancel the flash sale on "${sale.product_name}"?`);
    if (!confirmed) return;

    this.actionLoading.set(sale.id);
    this.api
      .cancelFlashSale(sale.id)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: () => {
          this.actionLoading.set('');
          this.loadFlashSales(this.flashSaleMeta().page);
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to cancel the flash sale.'));
          this.actionLoading.set('');
        },
      });
  }

  loadOrders(page = 1): void {
    this.actionLoading.set('orders');
    this.api
      .operationOrders(page, this.orderStatus(), this.paymentStatus())
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (result) => {
          this.orders.set(result.items);
          this.orderMeta.set(result.meta);
          this.actionLoading.set('');
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to load order operations.'));
          this.actionLoading.set('');
        },
      });
  }

  viewCouponUsage(coupon: CouponModel, page = 1): void {
    this.selectedCoupon.set(coupon);
    this.actionLoading.set(`coupon-usage-${coupon.id}`);
    this.api
      .couponRedemptions(coupon.id, this.redemptionStatus(), page)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (result) => {
          this.selectedCoupon.set(result.coupon);
          this.couponRedemptions.set(result.items);
          this.couponRedemptionMeta.set(result.meta);
          this.actionLoading.set('');
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to load coupon usage.'));
          this.actionLoading.set('');
        },
      });
  }

  closeCouponUsage(): void {
    this.selectedCoupon.set(null);
    this.couponRedemptions.set([]);
    this.redemptionStatus.set('');
  }

  createAdminAccount(): void {
    const draft: CreateAdminAccountDraft = {
      name: this.newAdminName().trim(),
      lastname: this.newAdminLastname().trim(),
      email: this.newAdminEmail().trim().toLowerCase(),
      password: this.newAdminPassword(),
    };
    if (!draft.name || !draft.lastname || !draft.email || draft.password.length < 12) {
      this.error.set('Admin name, email, and a 12+ character password are required.');
      return;
    }
    this.actionLoading.set('admin-create');
    this.api
      .createAdminAccount(draft)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (user) => {
          this.users.update((items) => [user, ...items]);
          this.newAdminName.set('');
          this.newAdminLastname.set('');
          this.newAdminEmail.set('');
          this.newAdminPassword.set('');
          this.actionLoading.set('');
          this.loadDashboard();
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to create admin account.'));
          this.actionLoading.set('');
        },
      });
  }

  openAdminAccess(user: UserModel): void {
    this.accessTarget.set(user);
    this.accessLevel.set(user.role.includes('admin_manager') ? 'admin_manager' : 'admin');
    this.accessReason.set('');
    this.accessPassword.set('');
    this.accessError.set('');
  }

  closeAdminAccess(): void {
    this.accessTarget.set(null);
    this.accessPassword.set('');
  }

  /** Turns two-step sign-in off for an admin who lost their authenticator. */
  resetTwoFactor(): void {
    const target = this.accessTarget();
    if (!target) return;
    const reason = this.accessReason().trim();
    const password = this.accessPassword();
    if ([...reason].length < 10 || [...reason].length > 500 || !password) {
      this.accessError.set('Give a reason of 10-500 characters and your current password.');
      return;
    }
    this.actionLoading.set('admin-access');
    this.accessError.set('');
    this.api
      .resetTwoFactor(target.id, reason, password)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: () => {
          this.actionLoading.set('');
          this.closeAdminAccess();
          this.loadAuditLogs();
        },
        error: (error: HttpErrorResponse) => {
          this.accessError.set(
            error.status === 404
              ? 'This admin does not use two-step sign-in.'
              : apiErrorMessage(error, 'Unable to reset two-step sign-in.'),
          );
          this.actionLoading.set('');
        },
      });
  }

  changeAdminAccess(): void {
    const target = this.accessTarget();
    if (!target) return;
    const reason = this.accessReason().trim();
    const password = this.accessPassword();
    if ([...reason].length < 10 || [...reason].length > 500 || !password) {
      this.accessError.set('Give a reason of 10-500 characters and your current password.');
      return;
    }
    this.actionLoading.set('admin-access');
    this.accessError.set('');
    this.api
      .changeAdminAccess(target.id, {
        access: this.accessLevel(),
        reason,
        current_password: password,
      })
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (change) => {
          this.users.update((users) =>
            users.map((user) =>
              user.id === change.user_id ? { ...user, role: change.role } : user,
            ),
          );
          this.actionLoading.set('');
          this.closeAdminAccess();
          this.loadAuditLogs();
        },
        error: (error: HttpErrorResponse) => {
          this.accessError.set(apiErrorMessage(error, 'Unable to change admin access.'));
          this.actionLoading.set('');
        },
      });
  }

  loadAuditLogs(): void {
    this.actionLoading.set('audit');
    this.api
      .auditLogs(this.auditReference())
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (result) => {
          this.auditLogs.set(result.items);
          this.actionLoading.set('');
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to search the admin audit.'));
          this.actionLoading.set('');
        },
      });
  }

  loadReservationIssues(page = 1): void {
    this.actionLoading.set('reservations');
    this.api
      .reservationIssues(page)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (result) => {
          this.reservationIssues.set(result.items);
          this.reservationIssueMeta.set(result.meta);
          this.actionLoading.set('');
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to load inventory reservation issues.'));
          this.actionLoading.set('');
        },
      });
  }

  reconcileReservation(reservation: AdminStockReservationModel): void {
    const checkoutId = reservation.checkout_id;
    this.actionLoading.set(`reconcile-${checkoutId}`);
    this.api
      .reconcileReservation(checkoutId)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (result) => {
          this.reconcileOutcomes.update((outcomes) => ({
            ...outcomes,
            [checkoutId]: result.outcome,
          }));
          this.actionLoading.set('');
          this.loadReservationIssues(this.reservationIssueMeta().page);
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to reconcile the reservation.'));
          this.actionLoading.set('');
        },
      });
  }

  loadDeadLetters(page = 1): void {
    this.actionLoading.set('dead-letters');
    this.api
      .outboxEvents('dead', page)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (result) => {
          this.deadLetters.set(result.items);
          this.deadLetterMeta.set(result.meta);
          this.actionLoading.set('');
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to load dead-lettered notifications.'));
          this.actionLoading.set('');
        },
      });
  }

  replayOutboxEvent(event: AdminOutboxEventModel): void {
    this.actionLoading.set(`replay-${event.id}`);
    this.api
      .replayOutboxEvent(event.id)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: () => {
          this.deadLetters.update((events) => events.filter((item) => item.id !== event.id));
          this.deadLetterMeta.update((meta) => ({ ...meta, total: Math.max(0, meta.total - 1) }));
          this.actionLoading.set('');
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to replay the notification event.'));
          this.actionLoading.set('');
        },
      });
  }

  updateCouponStatus(
    coupon: CouponModel,
    status: 'draft' | 'scheduled' | 'active' | 'paused',
  ): void {
    this.actionLoading.set(`coupon-${coupon.id}`);
    this.api
      .updateCouponStatus(coupon.id, status)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (updated) => {
          this.coupons.update((items) =>
            items.map((item) => (item.id === updated.id ? updated : item)),
          );
          this.actionLoading.set('');
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to update coupon status.'));
          this.actionLoading.set('');
        },
      });
  }

  replySupportTicket(ticket: SupportTicketModel, message: string): void {
    const body = message.trim();
    if (!body) return;
    this.actionLoading.set(`ticket-${ticket.id}`);
    this.api
      .replySupportTicket(ticket.id, body)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: () => {
          this.actionLoading.set('');
          this.loadDashboard();
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to send support reply.'));
          this.actionLoading.set('');
        },
      });
  }

  updateSupportTicket(
    ticket: SupportTicketModel,
    status: SupportTicketModel['status'],
    priority: SupportTicketModel['priority'],
  ): void {
    this.actionLoading.set(`ticket-${ticket.id}`);
    this.api
      .updateSupportTicket(ticket.id, status, priority)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: () => {
          this.actionLoading.set('');
          this.loadDashboard();
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to update support ticket.'));
          this.actionLoading.set('');
        },
      });
  }

  resolveRefund(
    refund: RefundRequestModel,
    status: 'approved_pending_provider' | 'rejected',
    resolution: string,
  ): void {
    const note = resolution.trim();
    if (!note) {
      this.error.set('A resolution note is required.');
      return;
    }
    this.actionLoading.set(`refund-${refund.id}`);
    this.api
      .resolveRefund(refund.id, status, note)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: () => {
          this.actionLoading.set('');
          this.loadDashboard();
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to update refund request.'));
          this.actionLoading.set('');
        },
      });
  }

  retryRefundReconciliation(refund: RefundRequestModel): void {
    this.actionLoading.set(`refund-reconcile-${refund.id}`);
    this.api
      .retryRefundReconciliation(refund.id)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: () => {
          this.actionLoading.set('');
          this.loadDashboard();
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to recheck the provider refund.'));
          this.actionLoading.set('');
        },
      });
  }

  private dateInputValue(value: Date): string {
    return value.toISOString().slice(0, 10);
  }

  private recoverSection<T>(section: string, request: Observable<T>, fallback: T): Observable<T> {
    return request.pipe(
      catchError((error: HttpErrorResponse) => {
        this.sectionErrors.update((sections) => ({
          ...sections,
          [section]: apiErrorMessage(error, `${section} could not be loaded.`),
        }));
        return of(fallback);
      }),
    );
  }

  private emptyMeta(): PageMeta {
    return { page: 1, limit: 20, total: 0, total_pages: 0 };
  }

  private emptyOperationsSummary(): AdminOperationsSummary {
    return {
      orders: {
        total: 0,
        paid_gmv_satang: 0,
        discount_satang: 0,
        awaiting_payment: 0,
        awaiting_shipment: 0,
        statuses: {},
        payment_statuses: {},
      },
      coupons: {
        total: 0,
        active: 0,
        platform: 0,
        seller: 0,
        redeemed_uses: 0,
        reserved_uses: 0,
        budget_satang: 0,
        redeemed_budget_satang: 0,
        reserved_budget_satang: 0,
      },
      queues: { notification_outbox: {} },
      review_queue: {
        open_support_tickets: 0,
        urgent_tickets: 0,
        pending_refunds: 0,
      },
      generated_at: '',
    };
  }
}
