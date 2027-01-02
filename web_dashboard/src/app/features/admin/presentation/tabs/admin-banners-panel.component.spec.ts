import { HttpErrorResponse } from '@angular/common/http';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { Observable, of, throwError } from 'rxjs';

import { AdminApiService } from '../../data-access/admin-api.service';
import type { HomeBannerListModel, HomeBannerModel } from '../../domain/admin.models';
import { fromLocalInput, toLocalInput } from '../admin-view';
import { AdminBannersPanelComponent } from './admin-banners-panel.component';

const sale = { title_en: 'Sale', title_th: 'ลดราคา', starts_at: '2027-01-05T02:00:00.000Z' };
const food: HomeBannerModel = {
  title_en: 'Food',
  title_th: 'อาหาร',
  link_type: 'category',
  link_value: 'Food',
};
const picture = '/media/images/banner/0123456789abcdef0123456789abcdef.jpg';

describe('AdminBannersPanelComponent', () => {
  const api = {
    homeBanners: vi.fn((): Observable<HomeBannerListModel> =>
      of({ version: 2, items: [sale, food] }),
    ),
    saveHomeBanners: vi.fn((list: HomeBannerListModel) =>
      of({ version: list.version + 1, items: list.items }),
    ),
    uploadBannerImage: vi.fn(() => of(picture)),
  };
  let fixture: ComponentFixture<AdminBannersPanelComponent>;
  let page: HTMLElement;

  beforeEach(async () => {
    vi.clearAllMocks();
    await TestBed.configureTestingModule({
      imports: [AdminBannersPanelComponent],
      providers: [{ provide: AdminApiService, useValue: api }],
    }).compileComponents();
    fixture = TestBed.createComponent(AdminBannersPanelComponent);
    fixture.detectChanges();
    page = fixture.nativeElement as HTMLElement;
  });

  const click = (label: string): void => {
    const button = [...page.querySelectorAll('button')].find(
      (item) => (item.getAttribute('aria-label') ?? item.textContent?.trim()) === label,
    );
    button?.click();
    fixture.detectChanges();
  };
  const set = (
    row: number,
    label: string,
    value: string,
    event: 'input' | 'change' = 'input',
  ): void => {
    const field = [...page.querySelectorAll('li')[row].querySelectorAll('label')]
      .find((item) => item.textContent?.trim().startsWith(label))
      ?.querySelector<HTMLInputElement | HTMLSelectElement>('input, select');
    if (!field) throw new Error(`no field ${label}`);
    field.value = value;
    field.dispatchEvent(new Event(event));
    fixture.detectChanges();
  };

  it('saves new, reordered and planned banners with the version it read', () => {
    click('Move down Sale');
    click('Add banner');
    set(2, 'English title', 'New shop');
    click('Save banners');
    expect(page.textContent).toContain('Give every banner an English and a Thai title.');
    expect(api.saveHomeBanners).not.toHaveBeenCalled();

    set(2, 'Thai title', 'ร้านใหม่');
    set(2, 'Opens', 'shop', 'change');
    set(2, 'Id or code to open', ' abc ');
    set(2, 'Ends', '2027-02-01T09:30', 'change');
    click('Save banners');
    expect(api.saveHomeBanners).toHaveBeenCalledWith({
      version: 2,
      items: [
        food,
        sale,
        {
          title_en: 'New shop',
          title_th: 'ร้านใหม่',
          link_type: 'shop',
          link_value: 'abc',
          ends_at: new Date('2027-02-01T09:30').toISOString(),
        },
      ],
    });
    expect(page.textContent).toContain('Banners saved.');
  });

  it('shows the totals of saved banners only', () => {
    api.homeBanners.mockReturnValueOnce(
      of({
        version: 2,
        items: [
          { ...sale, id: 'a' },
          { ...food, id: 'b' },
        ],
        totals: { a: { shown: 1200, tapped: 30 } },
      }),
    );
    click('Reload banners');
    click('Add banner');
    const rows = [...page.querySelectorAll('li')].map((row) => row.textContent ?? '');
    expect(rows[0]).toContain('Shown 1,200 · Tapped 30 (2.5%)');
    expect(rows[1]).toContain('Shown 0 · Tapped 0');
    expect(rows[2]).not.toContain('Shown');
  });

  it('uploads a picture for its banner and can take it off', () => {
    const input = page.querySelector<HTMLInputElement>('input[type="file"]');
    const file = new File(['x'], 'sale.png', { type: 'image/png' });
    Object.defineProperty(input, 'files', { value: [file] });
    input?.dispatchEvent(new Event('change'));
    fixture.detectChanges();
    expect(api.uploadBannerImage).toHaveBeenCalledWith(file);
    expect(page.querySelector('img')?.src).toContain('-thumb.jpg');
    click('Remove picture');
    expect(page.querySelector('img')).toBeNull();
  });

  it('keeps the edits and says why when the API refuses', () => {
    api.saveHomeBanners.mockReturnValueOnce(
      throwError(
        () =>
          new HttpErrorResponse({
            status: 409,
            error: { code: 'banners_changed', error: 'someone else changed the banners' },
          }),
      ),
    );
    click('Remove Food');
    click('Save banners');
    expect(page.querySelector('[role="alert"]')?.textContent).toContain(
      'someone else changed the banners',
    );
    expect(page.querySelectorAll('li')).toHaveLength(1);
  });

  it('shows times in the local zone and sends them back unchanged', () => {
    expect(fromLocalInput(toLocalInput(sale.starts_at))).toBe(sale.starts_at);
    expect(toLocalInput(undefined)).toBe('');
    expect(fromLocalInput('')).toBeUndefined();
  });
});
