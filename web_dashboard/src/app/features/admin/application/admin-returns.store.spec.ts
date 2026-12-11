import { HttpErrorResponse } from '@angular/common/http';
import { TestBed } from '@angular/core/testing';
import { of, throwError } from 'rxjs';

import { AdminApiService } from '../data-access/admin-api.service';
import { AdminReturnsStore } from './admin-returns.store';

describe('AdminReturnsStore', () => {
  const meta = { page: 1, limit: 50, total: 1, total_pages: 1 };
  let api: Record<string, ReturnType<typeof vi.fn>>;
  let store: AdminReturnsStore;

  beforeEach(() => {
    api = { returns: vi.fn(() => of({ items: [{ id: 'r1' }], meta })) };
    TestBed.configureTestingModule({
      providers: [AdminReturnsStore, { provide: AdminApiService, useValue: api }],
    });
    store = TestBed.inject(AdminReturnsStore);
  });

  it('loads open returns first and refilters from page 1', () => {
    store.load();
    expect(api['returns']).toHaveBeenCalledWith(1, 'open');
    expect(store.rows()).toHaveLength(1);
    expect(store.loading()).toBe(false);

    store.load(3);
    expect(api['returns']).toHaveBeenLastCalledWith(3, 'open');
    store.setStatus('closed');
    expect(api['returns']).toHaveBeenLastCalledWith(1, 'closed');
  });

  it('shows the API error and stops loading', () => {
    api['returns'].mockReturnValue(
      throwError(
        () =>
          new HttpErrorResponse({
            status: 400,
            error: { error: 'admin query filter is invalid', code: 'bad_request' },
          }),
      ),
    );
    store.load();
    expect(store.error()).toBeTruthy();
    expect(store.loading()).toBe(false);
  });
});
