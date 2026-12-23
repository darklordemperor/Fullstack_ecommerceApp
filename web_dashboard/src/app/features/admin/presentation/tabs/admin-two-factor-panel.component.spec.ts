import { TestBed } from '@angular/core/testing';
import { of } from 'rxjs';

import { AdminApiService } from '../../data-access/admin-api.service';
import { AdminTwoFactorPanelComponent } from './admin-two-factor-panel.component';

describe('AdminTwoFactorPanelComponent', () => {
  it('goes from off to on and shows the recovery codes once', async () => {
    const statuses = [
      { enabled: false, recovery_codes_left: 0 },
      { enabled: true, recovery_codes_left: 10 },
    ];
    const api = {
      twoFactor: vi.fn(() => of(statuses.shift())),
      setUpTwoFactor: vi.fn(() => of({ secret: 'ABCD2345', otpauth_uri: 'otpauth://totp/x' })),
      enableTwoFactor: vi.fn(() => of(['aaaa-bbbb-cccc-dddd'])),
    };
    await TestBed.configureTestingModule({
      imports: [AdminTwoFactorPanelComponent],
      providers: [{ provide: AdminApiService, useValue: api }],
    }).compileComponents();
    const fixture = TestBed.createComponent(AdminTwoFactorPanelComponent);
    const text = (): string => {
      fixture.detectChanges();
      return (fixture.nativeElement as HTMLElement).textContent ?? '';
    };
    expect(text()).toContain('Off.');

    fixture.componentInstance.password.set('abc12345');
    fixture.componentInstance.start();
    expect(api.setUpTwoFactor).toHaveBeenCalledWith('abc12345');
    expect(text()).toContain('ABCD2345');

    fixture.componentInstance.code.set('123456');
    fixture.componentInstance.enable();
    expect(api.enableTwoFactor).toHaveBeenCalledWith('123456');
    expect(text()).toContain('aaaa-bbbb-cccc-dddd');
    expect(text()).toContain('10 recovery codes left');
    expect(text()).not.toContain('ABCD2345');
  });
});
