import type { PageMeta } from './inventory-movement.model';

/** How many customers wait for one of the seller's sold-out products. */
export interface RestockDemandModel {
  readonly product_id: string;
  readonly product_name: string;
  readonly waiting: number;
}

export interface RestockDemandPage {
  readonly items: RestockDemandModel[];
  readonly meta: PageMeta;
}
