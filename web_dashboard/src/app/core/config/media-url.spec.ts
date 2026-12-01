import { resolveMediaUrl } from './media-url';

const STORED = '/media/images/product/0123456789abcdef0123456789abcdef.jpg';

describe('resolveMediaUrl', () => {
  it('resolves API-relative media paths against the API origin', () => {
    expect(resolveMediaUrl(STORED, 'http://localhost:8080/api/v1')).toBe(`http://localhost:8080${STORED}`);
  });

  it('uses the thumbnail of stored images only', () => {
    expect(resolveMediaUrl(STORED, 'https://api.acme.test/api/v1', true)).toBe(
      'https://api.acme.test/media/images/product/0123456789abcdef0123456789abcdef-thumb.jpg',
    );
    expect(resolveMediaUrl('https://example.com/images/product/a.jpg', 'https://api.acme.test/api/v1', true)).toBe(
      'https://example.com/images/product/a.jpg',
    );
  });

  it('passes other references through', () => {
    expect(resolveMediaUrl('data:image/png;base64,AA==', 'http://localhost:8080/api/v1')).toBe(
      'data:image/png;base64,AA==',
    );
  });
});
