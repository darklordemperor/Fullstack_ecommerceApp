import { HttpClient, HttpParams } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { Observable, map } from 'rxjs';

import { API_BASE_URL } from '../../../core/config/api-base-url';
import type { ApiEnvelope } from '../../../core/http/api-envelope';
import type { InventoryMovementPage, PageMeta } from '../domain/inventory-movement.model';
import type { RestockDemandModel, RestockDemandPage } from '../domain/restock-demand.model';

@Injectable({ providedIn: 'root' })
export class SellerApiService {
  private readonly http = inject(HttpClient);
  private readonly baseUrl = inject(API_BASE_URL);

  inventoryMovements(page = 1): Observable<InventoryMovementPage> {
    const params = new HttpParams().set('page', page).set('limit', 20);
    return this.http
      .get<ApiEnvelope<InventoryMovementPage>>(`${this.baseUrl}/seller/inventory-movements`, {
        params,
      })
      .pipe(map((response) => response.data));
  }

  /** Products customers wait for, most wanted first; `meta` sits beside `data`. */
  restockDemand(page = 1): Observable<RestockDemandPage> {
    const params = new HttpParams().set('page', page).set('limit', 10);
    return this.http
      .get<ApiEnvelope<RestockDemandModel[]> & { readonly meta: PageMeta }>(
        `${this.baseUrl}/seller/restock-demand`,
        { params },
      )
      .pipe(map((response) => ({ items: response.data, meta: response.meta })));
  }
}
