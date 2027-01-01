# Why does a second field appear after sign-in?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Client integration and release

An administrator enters a password and the form asks for an authenticator code.

```mermaid
flowchart TD
    A["Submit form"] --> B["Inspect error code"]
    B --> C["Request second factor"]
```

## Follow the implementation

The component supplies a trimmed code only when the store requests it. An HTTP error can therefore represent the next interaction.

[admin-login.component.ts · L20–26](../../web_dashboard/src/app/features/auth/presentation/admin-login.component.ts#L20-L26)

```typescript
readonly needsCode = this.auth.needsCode;
readonly loading = this.auth.loading;
readonly error = this.auth.error;

login(): void {
  this.auth.login(this.email(), this.password(), this.needsCode() ? this.code().trim() : '');
}
```

## Outcome and limits

The store handles two_factor_required separately, clears loading and exposes other errors as messages. The component also initializes demo sign-in values in source. Verify their removal or isolation before distribution.

[auth.store.ts · L47–53](../../web_dashboard/src/app/features/auth/application/auth.store.ts#L47-L53)

```typescript
  error: (error: HttpErrorResponse) => {
    const body = error.error as { code?: string } | null;
    if (body?.code === 'two_factor_required') this.needsCode.set(true);
    else this.error.set(apiErrorMessage(error, 'Unable to sign in.'));
    this.loading.set(false);
  },
});
```

## Check it

Inspect the success branch immediately above the error handler. Check that dashboard storage is populated only after the role check.

Related · [Why is a recently accepted authenticator code refused?](two-factor.md)

---

Previous · [Why does a browser block an API call that works from a terminal?](cors.md)

Next · [What if a shop name looks like a spreadsheet formula?](csv-export.md)
