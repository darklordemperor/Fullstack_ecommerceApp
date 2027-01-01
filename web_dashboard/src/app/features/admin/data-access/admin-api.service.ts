import { HttpClient, HttpParams } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { Observable, map } from 'rxjs';

import { API_BASE_URL } from '../../../core/config/api-base-url';
import type { ApiEnvelope } from '../../../core/http/api-envelope';
import type { UserModel } from '../../../shared/domain/user.model';
import type {
  AdminUserStatus,
  AdminAuditLogModel,
  AdminOperationsSummary,
  AdminProductQuestionModel,
  AdminSalesReportModel,
  ContentReportReason,
  ContentReportStatus,
  ContentReportTarget,
  AdminFlashSaleFilter,
  AdminFlashSaleModel,
  AdminOrderModel,
  AdminStats,
  AdminStockReservationModel,
  CouponDraft,
  CouponModel,
  CouponRedemptionPage,
  AdminAccessChangeModel,
  AdminOutboxEventModel,
  ReservationReconcileResult,
  AdminAccessDraft,
  CreateAdminAccountDraft,
  PageMeta,
  PagedData,
  ProductModel,
  ReportedContentModel,
  ReturnListFilter,
  ReturnRequestModel,
  HomeBannerListModel,
  ProductCategoryListModel,
  RecordPayoutDraft,
  RefundRequestModel,
  SellerPayoutAccountModel,
  SellerPayoutBalanceModel,
  SellerPayoutModel,
  SupportTicketModel,
  TwoFactorSetupModel,
  TwoFactorStatusModel,
} from '../domain/admin.models';

/** Admin users and products are requested this many at a time. */
export const ADMIN_LIST_PAGE_SIZE = 50;

/** Page parameters, plus the search when there is one. */
function listParams(page: number, search: string): HttpParams {
  const params = new HttpParams().set('page', page).set('limit', ADMIN_LIST_PAGE_SIZE);
  const trimmed = search.trim();
  return trimmed ? params.set('search', trimmed) : params;
}

/** A paged list answers `{ data: [...], meta: {...} }`. */
interface ListEnvelope<T> extends ApiEnvelope<T[] | null> {
  readonly meta?: PageMeta;
}

/** Reads a paged list; a response without meta (older API) is one page. */
function pagedList<T>(response: ListEnvelope<T>): PagedData<T> {
  const items = response.data ?? [];
  return {
    items,
    meta: response.meta ?? { page: 1, limit: items.length, total: items.length, total_pages: 1 },
  };
}

@Injectable({ providedIn: 'root' })
export class AdminApiService {
  private readonly http = inject(HttpClient);
  private readonly baseUrl = inject(API_BASE_URL);

  stats(): Observable<AdminStats> {
    return this.http
      .get<ApiEnvelope<AdminStats>>(`${this.baseUrl}/admin/stats`)
      .pipe(map((response) => response.data));
  }

  /** One page of users; the server applies `search` to every account. */
  users(page = 1, search = '', status: AdminUserStatus = 'all'): Observable<PagedData<UserModel>> {
    const base = listParams(page, search);
    const params = status === 'all' ? base : base.set('status', status);
    return this.http
      .get<ListEnvelope<UserModel>>(`${this.baseUrl}/admin/users`, { params })
      .pipe(map(pagedList));
  }

  /** One page of products; the server applies `search` to every product. */
  products(page = 1, search = ''): Observable<PagedData<ProductModel>> {
    const params = listParams(page, search);
    return this.http
      .get<ListEnvelope<ProductModel>>(`${this.baseUrl}/admin/products`, { params })
      .pipe(map(pagedList));
  }

  /** Platform sales for inclusive Asia/Bangkok dates (YYYY-MM-DD). */
  salesReport(from: string, to: string): Observable<AdminSalesReportModel> {
    const params = new HttpParams().set('from', from).set('to', to);
    return this.http
      .get<ApiEnvelope<AdminSalesReportModel>>(`${this.baseUrl}/admin/sales`, { params })
      .pipe(map((response) => response.data));
  }

  operationsSummary(): Observable<AdminOperationsSummary> {
    return this.http
      .get<ApiEnvelope<AdminOperationsSummary>>(`${this.baseUrl}/admin/operations/summary`)
      .pipe(map((response) => response.data));
  }

  operationOrders(
    page = 1,
    status = '',
    paymentStatus = '',
  ): Observable<PagedData<AdminOrderModel>> {
    let params = new HttpParams().set('page', page).set('limit', 20);
    if (status) params = params.set('status', status);
    if (paymentStatus) params = params.set('payment_status', paymentStatus);
    return this.http
      .get<ApiEnvelope<PagedData<AdminOrderModel>>>(`${this.baseUrl}/admin/operations/orders`, {
        params,
      })
      .pipe(map((response) => response.data));
  }

  reservationIssues(page = 1): Observable<PagedData<AdminStockReservationModel>> {
    const params = new HttpParams().set('page', page).set('limit', 20);
    return this.http
      .get<ApiEnvelope<PagedData<AdminStockReservationModel>>>(
        `${this.baseUrl}/admin/operations/reservations`,
        { params },
      )
      .pipe(map((response) => response.data));
  }

  reconcileReservation(checkoutId: string): Observable<ReservationReconcileResult> {
    return this.http
      .post<ApiEnvelope<ReservationReconcileResult>>(
        `${this.baseUrl}/admin/operations/reservations/${checkoutId}/reconcile`,
        {},
      )
      .pipe(map((response) => response.data));
  }

  outboxEvents(status: 'dead' | 'failed', page = 1): Observable<PagedData<AdminOutboxEventModel>> {
    const params = new HttpParams().set('status', status).set('page', page).set('limit', 20);
    return this.http
      .get<ApiEnvelope<PagedData<AdminOutboxEventModel>>>(
        `${this.baseUrl}/admin/operations/outbox`,
        { params },
      )
      .pipe(map((response) => response.data));
  }

  replayOutboxEvent(eventId: string): Observable<unknown> {
    return this.http.post(`${this.baseUrl}/admin/operations/outbox/${eventId}/replay`, {});
  }

  setBanned(userId: string, banned: boolean): Observable<unknown> {
    return this.http.put(`${this.baseUrl}/admin/users/${userId}/ban`, {
      banned,
    });
  }

  deleteProduct(productId: string): Observable<unknown> {
    return this.http.delete(`${this.baseUrl}/admin/products/${productId}`);
  }

  /** One page of product questions; the server applies `search` before paging. */
  questions(page = 1, search = ''): Observable<PagedData<AdminProductQuestionModel>> {
    const params = listParams(page, search);
    return this.http
      .get<ListEnvelope<AdminProductQuestionModel>>(`${this.baseUrl}/admin/questions`, { params })
      .pipe(map(pagedList));
  }

  /**
   * Removes a question; the server records it in the audit log, closes its
   * reports and tells the asker the reason.
   */
  deleteQuestion(questionId: string, reason: ContentReportReason = 'other'): Observable<unknown> {
    return this.http.delete(`${this.baseUrl}/admin/questions/${questionId}`, {
      params: new HttpParams().set('reason', reason),
    });
  }

  /**
   * Removes a reported chat message: it stays in the chat as removed, its
   * reports close and the author is told the reason.
   */
  deleteChatMessage(messageId: string, reason: ContentReportReason = 'other'): Observable<unknown> {
    return this.http.delete(`${this.baseUrl}/admin/chat-messages/${messageId}`, {
      params: new HttpParams().set('reason', reason),
    });
  }

  /** Takes a shop's message to its followers down; the shop is told why. */
  deleteShopNews(newsId: string, reason: ContentReportReason = 'other'): Observable<unknown> {
    return this.http.delete(`${this.baseUrl}/admin/shop-news/${newsId}`, {
      params: new HttpParams().set('reason', reason),
    });
  }

  /** One page of reported reviews, questions, shop news and chat messages with the given status. */
  reports(
    page = 1,
    status: ContentReportStatus = 'open',
    type: ContentReportTarget | '' = '',
  ): Observable<PagedData<ReportedContentModel>> {
    let params = new HttpParams()
      .set('page', page)
      .set('limit', ADMIN_LIST_PAGE_SIZE)
      .set('status', status);
    if (type) params = params.set('type', type);
    return this.http
      .get<ListEnvelope<ReportedContentModel>>(`${this.baseUrl}/admin/reports`, { params })
      .pipe(map(pagedList));
  }

  /** Closes an item's open reports and keeps the item (audited). */
  dismissReports(type: ContentReportTarget, targetId: string): Observable<unknown> {
    return this.http.post(`${this.baseUrl}/admin/reports/${type}/${targetId}/dismiss`, {});
  }

  /** Every shop's returns: open ones waiting longest first, else newest first. */
  returns(page = 1, status: ReturnListFilter = 'open'): Observable<PagedData<ReturnRequestModel>> {
    const params = new HttpParams()
      .set('page', page)
      .set('limit', ADMIN_LIST_PAGE_SIZE)
      .set('status', status);
    return this.http
      .get<ListEnvelope<ReturnRequestModel>>(`${this.baseUrl}/admin/returns`, { params })
      .pipe(map(pagedList));
  }

  /** Removes a review (audited); its author is told the reason. */
  deleteReview(reviewId: string, reason: ContentReportReason): Observable<unknown> {
    return this.http.delete(`${this.baseUrl}/admin/reviews/${reviewId}`, {
      params: new HttpParams().set('reason', reason),
    });
  }

  /** Removes one photo from a review (audited). */
  deleteReviewPhoto(
    reviewId: string,
    url: string,
    reason: ContentReportReason,
  ): Observable<unknown> {
    return this.http.delete(`${this.baseUrl}/admin/reviews/${reviewId}/photos`, {
      params: new HttpParams().set('url', url).set('reason', reason),
    });
  }

  /** Removes the shop's reply from a review (audited); the review stays. */
  deleteReviewReply(reviewId: string, reason: ContentReportReason): Observable<unknown> {
    return this.http.delete(`${this.baseUrl}/admin/reviews/${reviewId}/reply`, {
      params: new HttpParams().set('reason', reason),
    });
  }

  /** One page of flash sales with the given status (`all` for every sale). */
  flashSales(
    page = 1,
    status: AdminFlashSaleFilter = 'all',
  ): Observable<PagedData<AdminFlashSaleModel>> {
    const params = listParams(page, '').set('status', status);
    return this.http
      .get<ListEnvelope<AdminFlashSaleModel>>(`${this.baseUrl}/admin/flash-sales`, { params })
      .pipe(map(pagedList));
  }

  /** Cancels a sale that has not ended; the server records it in the audit log. */
  cancelFlashSale(saleId: string): Observable<unknown> {
    return this.http.post(`${this.baseUrl}/admin/flash-sales/${saleId}/cancel`, {});
  }

  productCategories(): Observable<ProductCategoryListModel> {
    return this.http
      .get<ApiEnvelope<ProductCategoryListModel>>(`${this.baseUrl}/categories`)
      .pipe(map((response) => response.data));
  }

  /** Replaces the whole list; the server audits it and answers 409 for an old version. */
  saveProductCategories(list: ProductCategoryListModel): Observable<ProductCategoryListModel> {
    return this.http
      .put<ApiEnvelope<ProductCategoryListModel>>(`${this.baseUrl}/admin/categories`, list)
      .pipe(map((response) => response.data));
  }

  /** Every banner, planned and past ones included. */
  homeBanners(): Observable<HomeBannerListModel> {
    return this.http
      .get<ApiEnvelope<HomeBannerListModel>>(`${this.baseUrl}/admin/banners`)
      .pipe(map((response) => response.data));
  }

  /** Replaces the whole list; the server audits it and answers 409 for an old version. */
  saveHomeBanners(list: HomeBannerListModel): Observable<HomeBannerListModel> {
    return this.http
      .put<ApiEnvelope<HomeBannerListModel>>(`${this.baseUrl}/admin/banners`, list)
      .pipe(map((response) => response.data));
  }

  /** Stores a picture and answers its address, for a banner saved afterwards. */
  uploadBannerImage(file: File): Observable<string> {
    const body = new FormData();
    body.append('file', file);
    return this.http
      .post<ApiEnvelope<{ url: string }>>(`${this.baseUrl}/admin/banners/image`, body)
      .pipe(map((response) => response.data.url));
  }

  /** One page of sellers with money available to pay out. */
  payoutBalances(page = 1): Observable<PagedData<SellerPayoutBalanceModel>> {
    const params = listParams(page, '');
    return this.http
      .get<ListEnvelope<SellerPayoutBalanceModel>>(`${this.baseUrl}/admin/payouts/balances`, {
        params,
      })
      .pipe(map(pagedList));
  }

  /** One page of recorded payouts, newest first; one seller's when `sellerId` is set. */
  payouts(page = 1, sellerId = ''): Observable<PagedData<SellerPayoutModel>> {
    const base = listParams(page, '');
    const params = sellerId ? base.set('seller_id', sellerId) : base;
    return this.http
      .get<ListEnvelope<SellerPayoutModel>>(`${this.baseUrl}/admin/payouts`, { params })
      .pipe(map(pagedList));
  }

  /** Records a payout the admin already transferred off-platform; it moves no money. */
  recordPayout(draft: RecordPayoutDraft): Observable<SellerPayoutModel> {
    return this.http
      .post<ApiEnvelope<SellerPayoutModel>>(`${this.baseUrl}/admin/payouts`, draft)
      .pipe(map((response) => response.data));
  }

  /** The seller's full payout account; the server audits the read and answers 404 without one. */
  sellerPayoutAccount(sellerId: string): Observable<SellerPayoutAccountModel> {
    const url = `${this.baseUrl}/admin/sellers/${encodeURIComponent(sellerId)}/payout-account`;
    return this.http
      .get<ApiEnvelope<SellerPayoutAccountModel>>(url)
      .pipe(map((response) => response.data));
  }

  coupons(): Observable<CouponModel[]> {
    return this.http
      .get<ApiEnvelope<PagedData<CouponModel>>>(`${this.baseUrl}/admin/coupons`)
      .pipe(map((response) => response.data?.items ?? []));
  }

  couponPage(page = 1): Observable<PagedData<CouponModel>> {
    const params = new HttpParams().set('page', page).set('limit', 20);
    return this.http
      .get<ApiEnvelope<PagedData<CouponModel>>>(`${this.baseUrl}/admin/coupons`, { params })
      .pipe(map((response) => response.data));
  }

  createCoupon(draft: CouponDraft): Observable<CouponModel> {
    return this.http
      .post<ApiEnvelope<CouponModel>>(`${this.baseUrl}/admin/coupons`, draft)
      .pipe(map((response) => response.data));
  }

  updateCouponStatus(
    couponId: string,
    status: 'draft' | 'scheduled' | 'active' | 'paused',
  ): Observable<CouponModel> {
    return this.http
      .patch<ApiEnvelope<CouponModel>>(`${this.baseUrl}/admin/coupons/${couponId}/status`, {
        status,
      })
      .pipe(map((response) => response.data));
  }

  couponRedemptions(couponId: string, status = '', page = 1): Observable<CouponRedemptionPage> {
    let params = new HttpParams().set('page', page).set('limit', 20);
    if (status) params = params.set('status', status);
    return this.http
      .get<ApiEnvelope<CouponRedemptionPage>>(
        `${this.baseUrl}/admin/coupons/${couponId}/redemptions`,
        { params },
      )
      .pipe(map((response) => response.data));
  }

  auditLogs(reference = ''): Observable<PagedData<AdminAuditLogModel>> {
    let params = new HttpParams().set('limit', 25);
    if (reference.trim()) params = params.set('reference', reference.trim());
    return this.http
      .get<ApiEnvelope<PagedData<AdminAuditLogModel>>>(`${this.baseUrl}/admin/audit-logs`, {
        params,
      })
      .pipe(map((response) => response.data));
  }

  createAdminAccount(draft: CreateAdminAccountDraft): Observable<UserModel> {
    return this.http
      .post<ApiEnvelope<UserModel>>(`${this.baseUrl}/admin/admin-accounts`, draft)
      .pipe(map((response) => response.data));
  }

  changeAdminAccess(userId: string, draft: AdminAccessDraft): Observable<AdminAccessChangeModel> {
    return this.http
      .put<ApiEnvelope<AdminAccessChangeModel>>(
        `${this.baseUrl}/admin/admin-accounts/${userId}/access`,
        draft,
      )
      .pipe(map((response) => response.data));
  }

  twoFactor(): Observable<TwoFactorStatusModel> {
    return this.http
      .get<ApiEnvelope<TwoFactorStatusModel>>(`${this.baseUrl}/users/me/two-factor`)
      .pipe(map((response) => response.data));
  }

  setUpTwoFactor(password: string): Observable<TwoFactorSetupModel> {
    return this.http
      .post<ApiEnvelope<TwoFactorSetupModel>>(`${this.baseUrl}/users/me/two-factor/setup`, {
        current_password: password,
      })
      .pipe(map((response) => response.data));
  }

  enableTwoFactor(code: string): Observable<string[]> {
    return this.http
      .post<ApiEnvelope<{ recovery_codes: string[] }>>(
        `${this.baseUrl}/users/me/two-factor/enable`,
        { code },
      )
      .pipe(map((response) => response.data.recovery_codes));
  }

  disableTwoFactor(password: string, code: string): Observable<unknown> {
    return this.http.post(`${this.baseUrl}/users/me/two-factor/disable`, {
      current_password: password,
      code,
    });
  }

  resetTwoFactor(userId: string, reason: string, password: string): Observable<unknown> {
    return this.http.post(`${this.baseUrl}/admin/admin-accounts/${userId}/two-factor/reset`, {
      reason,
      current_password: password,
    });
  }

  supportTickets(): Observable<SupportTicketModel[]> {
    return this.http
      .get<ApiEnvelope<PagedData<SupportTicketModel>>>(`${this.baseUrl}/admin/support/tickets`)
      .pipe(map((response) => response.data?.items ?? []));
  }

  replySupportTicket(ticketId: string, message: string): Observable<unknown> {
    return this.http.post(`${this.baseUrl}/admin/support/tickets/${ticketId}/messages`, {
      message,
    });
  }

  updateSupportTicket(
    ticketId: string,
    status: SupportTicketModel['status'],
    priority: SupportTicketModel['priority'],
  ): Observable<unknown> {
    return this.http.put(`${this.baseUrl}/admin/support/tickets/${ticketId}/status`, {
      status,
      priority,
    });
  }

  refundRequests(): Observable<RefundRequestModel[]> {
    return this.http
      .get<ApiEnvelope<PagedData<RefundRequestModel>>>(`${this.baseUrl}/admin/refund-requests`)
      .pipe(map((response) => response.data?.items ?? []));
  }

  resolveRefund(
    refundId: string,
    status: 'approved_pending_provider' | 'rejected',
    resolution: string,
  ): Observable<unknown> {
    return this.http.put(`${this.baseUrl}/admin/refund-requests/${refundId}`, {
      status,
      resolution,
    });
  }

  retryRefundReconciliation(refundId: string): Observable<unknown> {
    return this.http.post(`${this.baseUrl}/admin/refund-requests/${refundId}/reconcile`, {});
  }
}
