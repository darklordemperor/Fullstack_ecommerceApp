# Why does typing wait before the users table changes?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Client behavior

An administrator wants a customer outside the visible page.

```mermaid
flowchart TD
    A["Typing"] --> B["350 ms pause"]
    B --> C["Filtered server page"]
```

## Follow the implementation

The store restarts a short timer while typing. The API service trims the search and requests pages of 50.

[admin-dashboard.store.ts · L171–175](../../web_dashboard/src/app/features/admin/application/admin-dashboard.store.ts#L171-L175)

```typescript
setSearch(value: string): void {
  this.search.set(value);
  clearTimeout(this.searchTimer);
  this.searchTimer = setTimeout(() => this.applySearch(value), ADMIN_SEARCH_DEBOUNCE_MS);
}
```

## Outcome and limits

The store clears its timer on destruction. Debouncing limits requests but by itself does not cancel an already sent request. Filtering only the visible rows would miss other matches.

[admin-api.service.ts · L49–56](../../web_dashboard/src/app/features/admin/data-access/admin-api.service.ts#L49-L56)

```typescript
export const ADMIN_LIST_PAGE_SIZE = 50;

/** Page parameters, plus the search when there is one. */
function listParams(page: number, search: string): HttpParams {
  const params = new HttpParams().set('page', page).set('limit', ADMIN_LIST_PAGE_SIZE);
  const trimmed = search.trim();
  return trimmed ? params.set('search', trimmed) : params;
}
```

## Check it

Compare the timer constant with the request parameters. Inspect admin-dashboard.store.spec.ts for search and reset cases.

[Read the local tests](../../web_dashboard/src/app/features/admin/application/admin-dashboard.store.spec.ts) for the scope of the assertions.

Related · [Why does the catalog return fewer rows than an admin list?](catalog-pages.md)

---

Previous · [Why can a dashboard count differ from the database total?](signals.md)

Next · [Where does the dashboard get its authorization header?](browser-session.md)
