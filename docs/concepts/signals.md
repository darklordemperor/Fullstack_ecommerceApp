# Why can a dashboard count differ from the database total?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Client behavior

An Angular signal is a value the UI can observe.

```mermaid
flowchart TD
    A["Loaded users"] --> B["Computed signals"]
    B --> C["Rows keyed by ID"]
```

## Follow the implementation

Derived counts use the loaded array. The users component uses OnPush and tracks each row with its stable account ID.

[admin-dashboard.store.ts · L129–139](../../web_dashboard/src/app/features/admin/application/admin-dashboard.store.ts#L129-L139)

```typescript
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
```

## Outcome and limits

A computed count over one page cannot represent every user in the database. Use response metadata for totals. Stable identity helps the renderer reuse rows during updates.

[admin-users-tab.component.html · L106–111](../../web_dashboard/src/app/features/admin/presentation/tabs/admin-users-tab.component.html#L106-L111)

```html
@for (user of store.users(); track user.id) {
  <tr class="hover:bg-faint">
    <td class="px-5 py-4">
      <div class="flex items-center gap-3">
        <div
          class="grid h-11 w-11 shrink-0 place-items-center rounded-2xl bg-brand/10 text-sm font-black text-brand-dark"
```

## Check it

Inspect the filter input and compare its length with the returned total when more than one page exists.

[Read the local tests](../../web_dashboard/src/app/features/admin/application/admin-dashboard.store.spec.ts) for the scope of the assertions.

Related · [Can a late page overwrite a new search?](paging.md)

---

Previous · [How does a seller see a different dashboard from an admin?](dashboard.md)

Next · [Why does typing wait before the users table changes?](admin-search.md)
