/** restocked: a received refund return put back into stock. */
export type InventoryMovementType = 'reserved' | 'committed' | 'released' | 'restocked';

export interface InventoryMovementModel {
  readonly id: string;
  readonly reservation_id: string;
  readonly checkout_id: string;
  readonly seller_id: string;
  readonly product_id: string;
  readonly product_name: string;
  readonly variant_id?: string;
  readonly quantity: number;
  readonly delta: number;
  readonly type: InventoryMovementType;
  readonly reason: string;
  readonly created_at: string;
}

export interface PageMeta {
  readonly page: number;
  readonly limit: number;
  readonly total: number;
  readonly total_pages: number;
  readonly has_next?: boolean;
  readonly has_previous?: boolean;
}

export interface InventoryMovementPage {
  readonly items: InventoryMovementModel[];
  readonly meta: PageMeta;
}
