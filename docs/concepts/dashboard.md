# How does a seller see a different dashboard from an admin?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Client behavior

Angular injects an authentication store into its root component.

```mermaid
flowchart TD
    A["AuthStore"] --> B["Role branch"]
    B --> C["Admin seller or login"]
```

## Follow the implementation

Its template chooses the administrator workspace, the seller inventory surface or sign-in. Each workspace is loaded only when its branch is shown.

[app.ts · L8–16](../../web_dashboard/src/app/app.ts#L8-L16)

```typescript
@Component({
  selector: 'app-root',
  imports: [AdminDashboardComponent, AdminLoginComponent, SellerDashboardComponent],
  templateUrl: './app.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class App {
  protected readonly auth = inject(AuthStore);
}
```

## Outcome and limits

An administrator branch takes precedence in this template. Browser state controls visibility, while the API independently checks permissions. A stale stored role may still lead to 403.

[app.html · L1–11](../../web_dashboard/src/app/app.html#L1-L11)

```html
@if (auth.isAdmin()) {
  @defer (on immediate) {
    <app-admin-dashboard [admin]="auth.user()!" (logoutRequested)="auth.logout()" />
  }
} @else if (auth.isSeller()) {
  @defer (on immediate) {
    <app-seller-dashboard [seller]="auth.user()!" (logoutRequested)="auth.logout()" />
  }
} @else {
  <app-admin-login />
}
```

## Check it

Follow the branch order and the logout outputs. Compare the seller surface with the API approval gate.

[Read the local tests](../../web_dashboard/src/app/app.spec.ts) for the scope of the assertions.

Related · [Can any signed-in user edit a shop?](permissions.md)

---

Previous · [How does a Thai product name display in English mode?](localization.md)

Next · [Why can a dashboard count differ from the database total?](signals.md)
