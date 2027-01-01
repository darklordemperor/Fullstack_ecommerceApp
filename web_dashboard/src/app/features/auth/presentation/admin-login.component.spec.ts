import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { vi } from 'vitest';

import { AuthStore } from '../application/auth.store';
import { AdminLoginComponent } from './admin-login.component';
import { SEEDED_ACCOUNT, type SeededAccount } from './seeded-account';

async function render(account: SeededAccount | null) {
  TestBed.configureTestingModule({
    imports: [AdminLoginComponent],
    providers: [
      { provide: SEEDED_ACCOUNT, useValue: account },
      {
        provide: AuthStore,
        useValue: {
          needsCode: signal(false),
          loading: signal(false),
          error: signal(''),
          login: vi.fn(),
        },
      },
    ],
  });
  const fixture = TestBed.createComponent(AdminLoginComponent);
  await fixture.whenStable();
  const page = fixture.nativeElement as HTMLElement;
  const field = (name: string) =>
    page.querySelector<HTMLInputElement>(`input[name=${name}]`)!.value;
  return { text: page.textContent ?? '', email: field('email'), password: field('password') };
}

describe('AdminLoginComponent', () => {
  it('starts empty and names no account outside development builds', async () => {
    const login = await render(null);
    expect(login.email).toBe('');
    expect(login.password).toBe('');
    expect(login.text).not.toContain('Seeded account');
  });

  it('fills in the seeded account of a development build', async () => {
    const login = await render({ email: 'demo@example.com', password: 'demo-only' });
    expect(login.email).toBe('demo@example.com');
    expect(login.password).toBe('demo-only');
    expect(login.text).toContain('demo@example.com / demo-only');
  });
});
