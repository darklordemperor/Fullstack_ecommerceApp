/**
 * Uploaded images use content-hash keys such as
 * `images/product/<32 hex>.jpg`, each with a 400 px `-thumb.jpg` sibling.
 */
const STORED_IMAGE = /\/images\/(product|banner|profile|legacy)\/[0-9a-f]{32}\.jpg$/;

/**
 * Turns a stored image reference into a loadable URL. Local development
 * storage returns API-relative `/media/...` paths, which belong to the API
 * origin rather than the dashboard's.
 */
export function resolveMediaUrl(reference: string, apiBaseUrl: string, thumbnail = false): string {
  let url = reference;
  if (thumbnail && STORED_IMAGE.test(url)) {
    url = `${url.slice(0, -'.jpg'.length)}-thumb.jpg`;
  }
  if (url.startsWith('/media/')) {
    return `${new URL(apiBaseUrl).origin}${url}`;
  }
  return url;
}
