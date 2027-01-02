export interface AdminStats {
  total_users: number;
  total_products: number;
  total_orders: number;
  total_revenue: number;
}

export interface ProductModel {
  id: string;
  seller_id: string;
  seller_name: string;
  name: string;
  description: string;
  price: number;
  price_satang?: number;
  stock: number;
  category: string;
  images: string[];
  /** Taken off the shop by its seller. */
  hidden?: boolean;
}

export interface PagedData<T> {
  items: T[];
  meta: PageMeta;
}

/** Account status the server narrows the admin user list by. */
export type AdminUserStatus = 'all' | 'active' | 'banned' | 'admin';

export interface PageMeta {
  page: number;
  limit: number;
  total: number;
  total_pages: number;
  has_next?: boolean;
  has_previous?: boolean;
}

export interface CouponModel {
  id: string;
  code: string;
  description: string;
  discount_type: 'percent' | 'fixed';
  discount_value: number;
  max_discount_satang: number;
  min_spend_satang: number;
  max_uses: number;
  used_count: number;
  reserved_count: number;
  per_user_limit: number;
  budget_satang: number;
  redeemed_budget_satang: number;
  reserved_budget_satang: number;
  active: boolean;
  status: 'draft' | 'scheduled' | 'active' | 'paused' | 'exhausted' | 'expired';
  owner_type: 'platform' | 'seller';
  owner_id?: string;
  created_by_id?: string;
  created_by_role: 'admin' | 'seller' | 'system' | 'legacy_unknown';
  visibility: 'public' | 'code_only' | 'followers';
  coupon_type: 'platform' | 'shop' | 'product';
  scope_type: 'all' | 'products';
  stacking_group: 'seller' | 'platform';
  funded_by: 'seller' | 'platform';
  starts_at: string;
  ends_at: string;
}

export interface CouponDraft {
  code: string;
  description: string;
  discount_type: 'percent' | 'fixed';
  discount_value: number;
  max_discount_satang: number;
  min_spend_satang: number;
  max_uses: number;
  per_user_limit: number;
  budget_satang: number;
  visibility: 'public' | 'code_only';
  status: 'draft' | 'scheduled' | 'active';
  active: boolean;
  starts_at: string;
  ends_at: string;
}

export interface SupportMessageModel {
  id: string;
  author_role: string;
  /** Empty when the message is only a photo. */
  body: string;
  photo?: ReviewPhotoModel;
  created_at: string;
}

/** A shopper's public product question, for moderation. */
export interface AdminProductQuestionModel {
  readonly id: string;
  readonly product_id: string;
  readonly product_name: string;
  readonly customer_name: string;
  readonly question: string;
  readonly answer?: string;
  readonly answered_at?: string;
  readonly created_at: string;
}

/** A seller's flash sale, as admins review and cancel it. */
export interface AdminFlashSaleModel {
  readonly id: string;
  readonly seller_id: string;
  readonly product_id: string;
  readonly product_name: string;
  readonly discount_percent: number;
  readonly quantity_limit: number;
  readonly remaining_units: number;
  readonly per_customer_limit: number;
  readonly starts_at: string;
  readonly ends_at: string;
  readonly cancelled_at?: string;
  readonly status: 'scheduled' | 'active' | 'sold_out' | 'ended' | 'cancelled';
}

/** The admin flash sale list filter; the server filters before paging. */
export type AdminFlashSaleFilter = 'all' | 'scheduled' | 'active' | 'ended' | 'cancelled';

export interface SupportTicketModel {
  id: string;
  subject: string;
  category: string;
  status: 'open' | 'in_progress' | 'resolved' | 'closed';
  priority: 'low' | 'normal' | 'high' | 'urgent';
  messages: SupportMessageModel[];
  updated_at: string;
}

export interface RefundRequestModel {
  id: string;
  order_id: string;
  reason: string;
  status:
    | 'pending'
    | 'manual_review'
    | 'approved_pending_provider'
    | 'provider_failed'
    | 'rejected'
    | 'completed';
  risk_score: number;
  risk_signals: string[];
  resolution?: string;
  amount_satang: number;
  currency: string;
  payment_provider: string;
  payment_reference: string;
  provider_refund_id?: string;
  provider_status?: 'pending' | 'requires_action' | 'succeeded' | 'failed' | 'canceled';
  provider_failure_reason?: string;
  provider_requested_at?: string;
  next_reconcile_at?: string;
  completed_at?: string;
  created_at: string;
  updated_at: string;
}

export interface AdminOperationsSummary {
  orders: {
    total: number;
    paid_gmv_satang: number;
    discount_satang: number;
    awaiting_payment: number;
    awaiting_shipment: number;
    statuses: Record<string, number>;
    payment_statuses: Record<string, number>;
  };
  coupons: {
    total: number;
    active: number;
    platform: number;
    seller: number;
    redeemed_uses: number;
    reserved_uses: number;
    budget_satang: number;
    redeemed_budget_satang: number;
    reserved_budget_satang: number;
  };
  queues: {
    notification_outbox: Record<string, number>;
    oldest_pending_at?: string;
    last_failure?: string;
  };
  review_queue: {
    open_support_tickets: number;
    urgent_tickets: number;
    pending_refunds: number;
  };
  generated_at: string;
}

export interface OrderCouponApplicationModel {
  coupon_id: string;
  code: string;
  owner_type: 'seller' | 'platform';
  coupon_type: string;
  funded_by: 'seller' | 'platform';
  stacking_group: 'seller' | 'platform';
  discount_satang: number;
}

export interface AdminOrderModel {
  id: string;
  customer_id: string;
  customer_name: string;
  seller_id: string;
  seller_name: string;
  item_count: number;
  subtotal_satang: number;
  discount_satang: number;
  seller_discount_satang: number;
  platform_discount_satang: number;
  coupon_applications: OrderCouponApplicationModel[];
  total_satang: number;
  status:
    'pending_payment' | 'paid' | 'processing' | 'shipped' | 'delivered' | 'cancelled' | 'refunded';
  payment_status: 'pending' | 'paid' | 'failed' | 'refunded';
  payment_provider?: string;
  payment_reference?: string;
  delivery_address: string;
  shipping_method: string;
  shipping_cost_satang: number;
  tracking_carrier?: string;
  tracking_number?: string;
  shipped_at?: string;
  delivered_at?: string;
  created_at: string;
  updated_at: string;
}

export interface CouponRedemptionModel {
  id: string;
  user_id: string;
  user_name: string;
  user_email: string;
  checkout_key: string;
  discount_satang: number;
  status: 'reserved' | 'redeemed' | 'released';
  reserved_at: string;
  redeemed_at?: string;
  released_at?: string;
  created_at: string;
}

export interface CouponRedemptionPage {
  coupon: CouponModel;
  items: CouponRedemptionModel[];
  meta: PageMeta;
}

export interface AdminAuditLogModel {
  id: string;
  actor_id: string;
  actor_email: string;
  request_id?: string;
  trace_id?: string;
  action: string;
  target_type: string;
  target_id: string;
  metadata?: Record<string, string>;
  created_at: string;
}

export interface AdminStockReservationModel {
  id: string;
  checkout_id: string;
  user_id: string;
  seller_id: string;
  product_id: string;
  product_name: string;
  variant_id?: string;
  quantity: number;
  status: string;
  payment_status: string;
  issue: 'expired' | 'stuck';
  overdue_seconds: number;
  expires_at: string;
  created_at: string;
  updated_at: string;
}

export interface CreateAdminAccountDraft {
  name: string;
  lastname: string;
  email: string;
  password: string;
}

export type ReservationReconcileOutcome =
  'released' | 'committed' | 'waiting_for_payment' | 'not_due' | 'nothing_to_do';

export interface ReservationReconcileResult {
  checkout_id: string;
  outcome: ReservationReconcileOutcome;
}

/** A notification outbox event that stopped being delivered (dead) or is still retrying (failed). */
export interface AdminOutboxEventModel {
  id: string;
  event_key: string;
  seller_id: string;
  type: string;
  status: 'dead' | 'failed';
  attempts: number;
  last_error: string;
  created_at: string;
  updated_at: string;
}

/** Access an admin manager can give another admin; `none` leaves a customer account. */
export type AdminAccessLevel = 'admin' | 'admin_manager' | 'none';

export interface AdminAccessDraft {
  access: AdminAccessLevel;
  reason: string;
  current_password: string;
}

export interface AdminAccessChangeModel {
  user_id: string;
  access: AdminAccessLevel;
  previous_access: AdminAccessLevel;
  role: string[];
  sessions_ended: boolean;
}

/** A seller's payout balance; money is in satang. Only sellers with money available are listed. */
export interface SellerPayoutBalanceModel {
  readonly seller_id: string;
  readonly seller_name: string;
  /** Delivered earnings past the hold, less commission, refunds and earlier payouts. */
  readonly available_satang: number;
  /** Earnings still inside the hold period. */
  readonly pending_satang: number;
  readonly has_payout_account: boolean;
}

/** A payout an admin recorded after transferring the money off-platform. */
export interface SellerPayoutModel {
  readonly id: string;
  readonly seller_id: string;
  readonly seller_name: string;
  readonly amount_satang: number;
  readonly reference: string;
  readonly note: string;
  readonly created_by_email: string;
  readonly created_at: string;
}

/** The bank account a seller entered for payouts; reading it is audited. */
export interface SellerPayoutAccountModel {
  readonly bank_name: string;
  readonly account_name: string;
  readonly account_number: string;
  readonly updated_at: string;
}

/** Records a payout that was already transferred; the API does not move money. */
export interface RecordPayoutDraft {
  readonly seller_id: string;
  readonly amount_satang: number;
  readonly reference: string;
  readonly note: string;
}

/** One Bangkok calendar day of the sales report; money is in satang. */
export interface AdminSalesDayModel {
  /** YYYY-MM-DD in Asia/Bangkok. */
  readonly date: string;
  /** Orders whose payment succeeded that day (refunded later included). */
  readonly gmv_satang: number;
  readonly orders: number;
  readonly units: number;
  /** Ledger commission booked that day, net of refund reversals. */
  readonly commission_satang: number;
  readonly refunds_satang: number;
  readonly refund_count: number;
  /** Orders cancelled before payment (cancel, expiry or failed payment). */
  readonly cancelled_orders: number;
}

export interface AdminSalesTotalsModel {
  readonly gmv_satang: number;
  readonly orders: number;
  readonly units: number;
  readonly average_order_satang: number;
  readonly commission_satang: number;
  readonly refunds_satang: number;
  readonly refund_count: number;
  readonly cancelled_orders: number;
  /** Units of orders paid in the range that came back (every shop). */
  readonly units_returned: number;
}

/**
 * One shop's returns: of the units in its orders paid in the range (refunded
 * ones included), how many came back in returns not declined or cancelled.
 */
export interface AdminSalesShopReturnsModel {
  readonly seller_id: string;
  readonly seller_name: string;
  readonly units_sold: number;
  readonly units_returned: number;
  /** Returned units per 10,000 sold, rounded half up. */
  readonly return_rate_bps: number;
}

/** Orders cancelled before payment for one reason. */
export interface CancelReasonOrdersModel {
  readonly reason: string;
  readonly orders: number;
}

export interface AdminSalesTopSellerModel {
  readonly seller_id: string;
  readonly seller_name: string;
  readonly gmv_satang: number;
  readonly orders: number;
  readonly units: number;
}

export interface AdminSalesTopProductModel {
  readonly product_id: string;
  readonly name: string;
  readonly seller_name: string;
  /** Line price times quantity, before order discounts. */
  readonly sales_satang: number;
  readonly units: number;
  readonly orders: number;
}

/** Loyalty points in the range; the last two are as of now. A point is one baht. */
export interface AdminSalesPointsModel {
  readonly earned: number;
  /** Earned points a refund took away again. */
  readonly taken_back: number;
  readonly spent: number;
  /** Spent points returned: the checkout was not paid, or its order was refunded. */
  readonly given_back: number;
  readonly expired: number;
  /** Customers can spend these now. */
  readonly outstanding: number;
  /** Spent before their order was refunded; the next points pay them back. */
  readonly owed: number;
}

/** GET /admin/sales: platform sales for inclusive Bangkok dates `from`..`to`. */
export interface AdminSalesReportModel {
  readonly from: string;
  readonly to: string;
  readonly timezone: string;
  readonly totals: AdminSalesTotalsModel;
  /** Every day of the range, in date order. */
  readonly daily: readonly AdminSalesDayModel[];
  readonly top_sellers: readonly AdminSalesTopSellerModel[];
  readonly top_products: readonly AdminSalesTopProductModel[];
  /** The most returned shops first, at most ten. */
  readonly shop_returns: readonly AdminSalesShopReturnsModel[];
  /** Why orders were cancelled before payment, the most common first. */
  readonly cancel_reasons: readonly CancelReasonOrdersModel[];
  readonly points: AdminSalesPointsModel;
  readonly commission: {
    readonly sales_satang: number;
    /** Refund reversals; zero or negative. */
    readonly reversals_satang: number;
    readonly net_satang: number;
  };
}

/**
 * What users can report. Reporting a question covers its seller answer; a
 * chat message is reported by the other participant of a private chat.
 */
export type ContentReportTarget = 'review' | 'question' | 'chat_message' | 'shop_news';

/** Why something was reported, and why an admin removed it. */
export type ContentReportReason = 'spam' | 'offensive' | 'off_topic' | 'personal_info' | 'other';

/** Where an item's reports stand. */
/** GET /admin/returns?status= */
export type ReturnListFilter = 'open' | 'closed' | 'all';

export type ReturnStatus =
  | 'requested'
  | 'approved'
  | 'rejected'
  | 'cancelled'
  | 'shipped_back'
  | 'received'
  | 'refund_requested'
  | 'replacement_shipped';

/** A returned order line, or some of its units. */
export interface ReturnItemModel {
  product_id: string;
  variant_id?: string;
  name: string;
  variant_name?: string;
  quantity: number;
  price_satang: number;
}

/** A customer's return or exchange of a delivered order, whole or in part. */
export interface ReturnRequestModel {
  id: string;
  order_id: string;
  seller_id: string;
  shop_name: string;
  customer_name: string;
  kind: 'refund' | 'exchange';
  reason: string;
  note?: string;
  /** What is wrong, as the customer photographed it. */
  photos?: readonly ReviewPhotoModel[];
  status: ReturnStatus;
  seller_note?: string;
  return_carrier?: string;
  return_tracking?: string;
  replacement_carrier?: string;
  replacement_tracking?: string;
  /** The refund request a refund return opened, decided in the refund queue. */
  refund_request_id?: string;
  order_total_satang: number;
  items?: ReturnItemModel[];
  /** True when only some of the order comes back. */
  partial?: boolean;
  /** What a refund return pays back. */
  refund_satang?: number;
  created_at: string;
  updated_at: string;
  resolved_at?: string;
  /** When the shop put a received refund return back into stock. */
  restocked_at?: string;
}

export type ContentReportStatus = 'open' | 'dismissed' | 'actioned';

/** A review photo and its list-size thumbnail. */
export interface ReviewPhotoModel {
  readonly url: string;
  readonly thumbnail_url: string;
}

/** One reported review, question or chat message with what reporters said about it. */
export interface ReportedContentModel {
  readonly target_type: ContentReportTarget;
  readonly target_id: string;
  readonly product_id: string;
  readonly product_name: string;
  /** The item was removed some other way; its text is empty. */
  readonly content_missing: boolean;
  readonly author_name: string;
  /** Review title and rating. */
  readonly title?: string;
  readonly rating?: number;
  /** Review body, question or chat message. */
  readonly text: string;
  /** For chat messages: the conversation (the rest of it is never shown). */
  readonly conversation_id?: string;
  /** The seller's answer to a question, or reply to a review. */
  readonly answer?: string;
  readonly photos: readonly ReviewPhotoModel[];
  readonly status: ContentReportStatus;
  readonly report_count: number;
  /** Reports per reason. */
  readonly reasons: Partial<Record<ContentReportReason, number>>;
  /** Latest non-empty notes, newest first (at most 3). */
  readonly notes: readonly string[];
  readonly first_reported_at: string;
  readonly last_reported_at: string;
}

export interface TwoFactorStatusModel {
  enabled: boolean;
  enabled_at?: string;
  recovery_codes_left: number;
}

export interface TwoFactorSetupModel {
  secret: string;
  otpauth_uri: string;
}

/** What a banner opens: nothing, a product, a shop or a category. */
export type HomeBannerLink = '' | 'product' | 'shop' | 'category';

/** A notice at the top of the app's home page. */
export interface HomeBannerModel {
  /** What its totals are counted under; missing until it is saved. */
  readonly id?: string;
  readonly title_en: string;
  readonly title_th: string;
  readonly text_en?: string;
  readonly text_th?: string;
  readonly image?: string;
  readonly link_type?: HomeBannerLink;
  /** The product's or shop's id, or the category's code. */
  readonly link_value?: string;
  readonly starts_at?: string;
  readonly ends_at?: string;
}

/** How often a banner was on screen and tapped; nothing tells by whom. */
export interface BannerTotalsModel {
  readonly shown: number;
  readonly tapped: number;
}

/** The banners in order; `version` guards against overwriting another admin. */
export interface HomeBannerListModel {
  readonly version: number;
  readonly items: readonly HomeBannerModel[];
  /** By banner id; a banner nobody saw yet is missing. */
  readonly totals?: Readonly<Record<string, BannerTotalsModel>>;
}

/** A category shoppers filter by; products store `code`, which never changes. */
export interface ProductCategoryModel {
  /** Empty for a category that is not saved yet. */
  readonly code: string;
  readonly name_en: string;
  readonly name_th: string;
}

/** The categories in shop order; `version` guards against overwriting another admin. */
export interface ProductCategoryListModel {
  readonly version: number;
  readonly items: readonly ProductCategoryModel[];
}
