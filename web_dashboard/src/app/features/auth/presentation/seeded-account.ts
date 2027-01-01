import { InjectionToken } from '@angular/core';

// Angular's build flag: a production build replaces it with `false` and drops
// the account below from the bundle.
declare const ngDevMode: unknown;

export interface SeededAccount {
  readonly email: string;
  readonly password: string;
}

/** The demo administrator that `SEED_DEMO_DATA` creates; null outside development builds. */
export const SEEDED_ACCOUNT = new InjectionToken<SeededAccount | null>('SEEDED_ACCOUNT', {
  providedIn: 'root',
  factory: () =>
    typeof ngDevMode === 'undefined' || ngDevMode
      ? { email: 'admin@example.com', password: 'abc12345' }
      : null,
});
