import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';

import { AdminDashboardStore } from '../../application/admin-dashboard.store';
import { AdminSupportPanelComponent } from './admin-support-panel.component';

describe('AdminSupportPanelComponent', () => {
  it('shows the photo a customer sent, without an empty text', async () => {
    const ticket = {
      id: 't1',
      subject: 'Broken lamp',
      category: 'order',
      status: 'open',
      priority: 'normal',
      messages: [
        { id: 'm1', author_role: 'customer', body: 'It is broken.', created_at: '' },
        {
          id: 'm2',
          author_role: 'customer',
          body: '',
          created_at: '',
          photo: { url: '/media/s1.jpg', thumbnail_url: '/media/s1-thumb.jpg' },
        },
      ],
      created_at: '',
      updated_at: '',
    };
    const store = {
      supportTickets: signal([ticket]),
      actionLoading: signal(''),
      replySupportTicket: vi.fn(),
      updateSupportTicket: vi.fn(),
    };
    await TestBed.configureTestingModule({
      imports: [AdminSupportPanelComponent],
      providers: [{ provide: AdminDashboardStore, useValue: store }],
    }).compileComponents();
    const fixture = TestBed.createComponent(AdminSupportPanelComponent);
    fixture.detectChanges();

    const root = fixture.nativeElement as HTMLElement;
    const photo = root.querySelector('a[target="_blank"]');
    expect(photo?.getAttribute('href')).toContain('/media/s1.jpg');
    expect(photo?.querySelector('img')?.getAttribute('src')).toContain('/media/s1-thumb.jpg');
    expect([...root.querySelectorAll('p.leading-5')].map((item) => item.textContent)).toEqual([
      'It is broken.',
    ]);
  });
});
