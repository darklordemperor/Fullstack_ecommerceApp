// The UI screenshot catalogue: which screens `npm run screens` captures, and
// the pure helpers it uses (Flutter route parsing, coverage, the PDF book).
// Kept free of Playwright and I/O so `npm run test:tools` can check it.

const GUEST = 'Flutter app — guest';
const CUSTOMER = 'Flutter app — customer';
const THAI = 'Flutter app — Thai language';
const DARK = 'Flutter app — dark mode';
const SELLER = 'Flutter app — seller';
const ADMIN = 'Flutter app — admin';
const DASHBOARD_SIGN_IN = 'Angular dashboard — sign in';
const DASHBOARD_ADMIN = 'Angular dashboard — admin';
const DASHBOARD_SELLER = 'Angular dashboard — seller';

/**
 * The screens `--only` asks for: ids starting with any of the comma-separated
 * prefixes. A screen without `path` continues from the one before it, so its
 * whole run back to the last screen with a `path` comes along.
 */
export function selectScreens(screens, only) {
  const prefixes = (only ?? '').split(',').map((prefix) => prefix.trim()).filter(Boolean);
  if (!prefixes.length) return screens;
  const wanted = new Set();
  screens.forEach((screen, index) => {
    if (!prefixes.some((prefix) => screen.id.startsWith(prefix))) return;
    let start = index;
    while (start > 0 && !screens[start].path) start--;
    for (let at = start; at <= index; at++) wanted.add(at);
  });
  return screens.filter((_, index) => wanted.has(index));
}

/** Flutter routes deliberately left out, with the reason. */
export const UNCAPTURED_ROUTES = {
  '/splash': 'shows only while the session loads and renders blank',
};

/**
 * One entry per screenshot, in book order.
 * - `app`: `flutter` (phone, 412×915) or `dashboard` (Angular, 1440×900, full page).
 * - `as`: who is signed in (`guest`, `customer`, `seller`, `admin`).
 * - `route`: the Flutter route pattern the screen shows (for coverage).
 * - `path(ids)`: where to navigate; ids come from the seeded API.
 *   Without `path` the shot continues from the previous screen.
 * - `actions`: steps the runner applies before the shot.
 * - `lang`: `th` switches the Flutter app to Thai first.
 * - `theme`: `dark` switches the Flutter app to its dark theme first.
 */
export const SCREENS = [
  // Flutter, signed out.
  { id: 'f02-login', app: 'flutter', as: 'guest', section: GUEST, title: 'Login', route: '/login', path: () => '/login' },
  { id: 'f03-login-validation', app: 'flutter', as: 'guest', section: GUEST, title: 'Login — validation errors', route: '/login',
    actions: [{ tap: 'Login', exact: true }] },
  { id: 'f04-register', app: 'flutter', as: 'guest', section: GUEST, title: 'Register (top)', route: '/register', path: () => '/register' },
  { id: 'f05-register-2', app: 'flutter', as: 'guest', section: GUEST, title: 'Register (bottom: privacy consent)', route: '/register',
    actions: [{ scroll: 800 }] },
  { id: 'f06-forgot-password', app: 'flutter', as: 'guest', section: GUEST, title: 'Forgot password', route: '/forgot-password', path: () => '/forgot-password' },
  { id: 'f07-privacy-policy', app: 'flutter', as: 'guest', section: GUEST, title: 'Privacy policy', route: '/privacy-policy', path: () => '/privacy-policy' },
  { id: 'f08-guest-product', app: 'flutter', as: 'guest', section: GUEST, title: 'Product detail (public link, signed out)', route: '/products/:id',
    path: (ids) => `/products/${ids.product.headphones}` },
  { id: 'f09-guest-seller', app: 'flutter', as: 'guest', section: GUEST, title: 'Seller storefront (public link, signed out)', route: '/sellers/:seller',
    path: (ids) => `/sellers/${ids.seller}` },

  // Flutter, customer.
  { id: 'f10-home', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Home — banner and catalog', route: '/home', path: () => '/home' },
  { id: 'f11-home-2', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Home — flash sale rail and recently viewed', route: '/home', actions: [{ scroll: 900 }] },
  { id: 'f12-home-3', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Home — paging', route: '/home', actions: [{ scroll: 12000 }] },
  { id: 'f13-home-category', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Home — Electronics category filter', route: '/home',
    path: () => '/home', actions: [{ tap: 'Electronics', exact: true }, { scroll: 4500 }] },
  { id: 'f14-home-search', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Home — search results ("shirt")', route: '/home',
    path: () => '/home', actions: [{ type: 'Search products', text: 'shirt' }, { press: 'Enter' }, { scroll: 4500 }] },
  { id: 'f15-saved-following', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Wishlist tab — followed shops', route: '/wishlist',
    path: () => '/wishlist', actions: [{ tap: 'Following' }] },
  { id: 'f17-product', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Product detail', route: '/products/:id',
    path: (ids) => `/products/${ids.product.headphones}` },
  { id: 'f18-product-2', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Product detail — seller and description', route: '/products/:id',
    actions: [{ scroll: 800 }] },
  { id: 'f19-product-3', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Product detail — reviews with a customer photo', route: '/products/:id',
    actions: [{ scroll: 1350 }, { scroll: 1350 }] },
  { id: 'f19a-review-photo', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Review photo, full screen', route: '/products/:id',
    actions: [{ tap: 'Photo 1 of 1' }] },
  { id: 'f19b-product-questions', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Product detail — questions and answers', route: '/products/:id',
    path: (ids) => `/products/${ids.product.headphones}`, actions: [{ scroll: 7500 }] },
  { id: 'f20-product-variants', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Product with size variants (Size M chosen)', route: '/products/:id',
    path: (ids) => `/products/${ids.product.tee}`, actions: [{ scroll: 500 }, { tap: 'Size M' }] },
  { id: 'f20b-product-flash-sale', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Product on flash sale (countdown, units left)', route: '/products/:id',
    path: (ids) => `/products/${ids.product.sneakers}` },
  { id: 'f21-product-soldout', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Sold-out product', route: '/products/:id',
    path: (ids) => `/products/${ids.product.serum}` },
  { id: 'f21b-compare', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Compare products', route: '/compare',
    path: () => '/compare' },
  { id: 'f22-seller-storefront', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Seller storefront', route: '/sellers/:seller',
    path: (ids) => `/sellers/${ids.seller}` },
  { id: 'f23-seller-storefront-2', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Seller storefront — vouchers and products', route: '/sellers/:seller',
    actions: [{ scroll: 900 }] },
  { id: 'f24-following', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Followed sellers', route: '/following', path: () => '/following' },
  { id: 'f25-cart', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Cart', route: '/cart', path: () => '/cart' },
  { id: 'f26-cart-selected', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Cart — items selected for checkout', route: '/cart',
    actions: [{ check: 0 }] },
  { id: 'f27-checkout', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Checkout — address and items', route: '/checkout',
    actions: [{ tap: 'Checkout' }] },
  { id: 'f28-checkout-2', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Checkout — vouchers, shipping and total', route: '/checkout',
    actions: [{ scroll: 800 }] },
  { id: 'f29-orders', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'My orders', route: '/orders', path: () => '/orders' },
  { id: 'f30-order-delivered', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Order detail — delivered', route: '/orders/:id',
    path: (ids) => `/orders/${ids.order.delivered}` },
  { id: 'f31-order-delivered-2', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Order detail — timeline and tracking', route: '/orders/:id',
    actions: [{ scroll: 800 }] },
  { id: 'f32-order-shipped', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Order detail — shipped with a shop voucher', route: '/orders/:id',
    path: (ids) => `/orders/${ids.order.shipped}` },
  { id: 'f32a-order-received', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Confirming that a parcel arrived (not confirmed)', route: '/orders/:id',
    actions: [{ tap: 'I have received it' }] },
  { id: 'f33-order-unpaid', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Order detail — awaiting payment (pay again / cancel)', route: '/orders/:id',
    path: (ids) => `/orders/${ids.order.unpaid}` },
  { id: 'f34-order-unpaid-2', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Order detail — stock reservation', route: '/orders/:id',
    actions: [{ scroll: 800 }] },
  { id: 'f35-cancel-dialog', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Cancel-order confirmation (not confirmed)', route: '/orders/:id',
    actions: [{ tap: 'Cancel order' }] },
  { id: 'f36-wishlist', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Wishlist', route: '/wishlist', path: () => '/wishlist' },
  { id: 'f36b-wishlist-share', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Sharing the wishlist by a link', route: '/wishlist',
    actions: [{ tap: 'Share wishlist' }] },
  { id: 'f37-notifications', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Notifications', route: '/notifications', path: () => '/notifications' },
  { id: 'f36a-shared-wishlist', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'A shared wishlist', route: '/wishlists/:code',
    path: (ids) => `/wishlists/${ids.wishlist}` },
  { id: 'f37a-push-preferences', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Notifications — push preferences with wishlist deals', route: '/notifications',
    path: () => '/notifications', actions: [{ tap: 'Push notification preferences' }, { scroll: 600 }] },
  { id: 'f38-support', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Support tickets', route: '/support', path: () => '/support' },
  { id: 'f39a-chats', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Chats with shops', route: '/chats', path: () => '/chats' },
  { id: 'f39b-chat', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Chat with a shop (product attached)', route: '/chats/:id',
    path: (ids) => `/chats/${ids.chat}?title=Demo+Seller+Shop` },
  { id: 'f39-refunds', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Refund requests', route: '/refund-requests', path: () => '/refund-requests' },
  { id: 'f39c-returns', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Returns and exchanges', route: '/returns', path: () => '/returns' },
  { id: 'f40-profile', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Profile', route: '/profile', path: () => '/profile' },
  { id: 'f41-profile-2', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Profile — account actions', route: '/profile', actions: [{ scroll: 800 }] },
  { id: 'f42-addresses', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Address book', route: '/addresses', path: () => '/addresses' },
  { id: 'f43-address-form', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Add address', route: '/addresses/form', path: () => '/addresses/form' },
  { id: 'f44-change-password', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Change password', route: '/change-password', path: () => '/change-password' },
  { id: 'f44-devices', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Signed-in devices', route: '/devices', path: () => '/devices' },
  { id: 'f44b-points', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Loyalty points', route: '/points', path: () => '/points' },
  { id: 'f44-vouchers', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'My vouchers', route: '/vouchers', path: () => '/vouchers' },
  { id: 'f44-change-email', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Change email', route: '/change-email', path: () => '/change-email' },
  { id: 'f45-verify-email', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Verify email', route: '/verify-email', path: () => '/verify-email' },
  { id: 'f46-privacy-settings', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Privacy and data export', route: '/privacy', path: () => '/privacy' },
  { id: 'f47-delete-account', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Delete account', route: '/delete-account', path: () => '/delete-account' },
  { id: 'f47s-shop-work', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Work for a shop', route: '/shop-work', path: () => '/shop-work' },
  { id: 'f48-seller-apply', app: 'flutter', as: 'customer', section: CUSTOMER, title: 'Apply to become a seller', route: '/seller-apply', path: () => '/seller-apply' },

  // Flutter, customer in Thai.
  { id: 'f51-th-home', app: 'flutter', as: 'customer', lang: 'th', section: THAI, title: 'Home (ไทย)', route: '/home', path: () => '/home' },
  { id: 'f52-th-paging', app: 'flutter', as: 'customer', lang: 'th', section: THAI, title: 'Home — paging (ไทย)', route: '/home', actions: [{ scroll: 12000 }] },
  { id: 'f53-th-product', app: 'flutter', as: 'customer', lang: 'th', section: THAI, title: 'Product detail (ไทย)', route: '/products/:id',
    path: (ids) => `/products/${ids.product.headphones}` },
  { id: 'f54-th-cart', app: 'flutter', as: 'customer', lang: 'th', section: THAI, title: 'Cart (ไทย)', route: '/cart', path: () => '/cart' },
  { id: 'f55-th-order', app: 'flutter', as: 'customer', lang: 'th', section: THAI, title: 'Order detail (ไทย)', route: '/orders/:id',
    path: (ids) => `/orders/${ids.order.delivered}` },
  { id: 'f56-th-profile', app: 'flutter', as: 'customer', lang: 'th', section: THAI, title: 'Profile (ไทย)', route: '/profile', path: () => '/profile' },

  // Flutter, customer in the dark theme (the floating tab bar on each tab).
  { id: 'f57-dark-home', app: 'flutter', as: 'customer', theme: 'dark', section: DARK, title: 'Home (dark)', route: '/home', path: () => '/home' },
  { id: 'f57a-dark-wishlist', app: 'flutter', as: 'customer', theme: 'dark', section: DARK, title: 'Wishlist (dark)', route: '/wishlist', path: () => '/wishlist' },
  { id: 'f57b-dark-cart', app: 'flutter', as: 'customer', theme: 'dark', section: DARK, title: 'Cart (dark)', route: '/cart', path: () => '/cart' },
  { id: 'f57c-dark-notifications', app: 'flutter', as: 'customer', theme: 'dark', section: DARK, title: 'Notifications (dark)', route: '/notifications', path: () => '/notifications' },
  { id: 'f57d-dark-profile', app: 'flutter', as: 'customer', theme: 'dark', section: DARK, title: 'Account (dark)', route: '/profile', path: () => '/profile' },

  // Flutter, seller.
  ...[
    ['Products', 'products'], ['Orders', 'orders'], ['Analytics', 'analytics'],
    ['Stock ledger', 'ledger'], ['Coupons', 'coupons'], ['Questions', 'questions'],
    ['Flash sales', 'flash-sales'], ['Payouts', 'payouts'],
  ].flatMap(([tab, slug], index) => [
    { id: `f6${index}a-seller-${slug}`, app: 'flutter', as: 'seller', section: SELLER, title: `Seller dashboard — ${tab}`, route: '/seller',
      path: () => '/seller', actions: [{ tab }] },
    { id: `f6${index}b-seller-${slug}-2`, app: 'flutter', as: 'seller', section: SELLER, title: `Seller dashboard — ${tab} (more)`, route: '/seller',
      actions: [{ scroll: 800 }] },
  ]),
  { id: 'f78-seller-order-cancel', app: 'flutter', as: 'seller', section: SELLER, title: 'Cancelling some products of a paid order (not confirmed)', route: '/seller',
    path: () => '/seller', actions: [{ tab: 'Orders' }, { tap: 'Cancel order' }, { check: 0 }] },
  { id: 'f79-seller-staff', app: 'flutter', as: 'seller', section: SELLER, title: 'Shop staff', route: '/seller/staff', path: () => '/seller/staff' },
  { id: 'f80-seller-product-new', app: 'flutter', as: 'seller', section: SELLER, title: 'New product', route: '/seller/product', path: () => '/seller/product' },
  { id: 'f81-seller-product-new-2', app: 'flutter', as: 'seller', section: SELLER, title: 'New product — photos and variants', route: '/seller/product',
    actions: [{ scroll: 900 }] },
  { id: 'f82-seller-product-edit', app: 'flutter', as: 'seller', section: SELLER, title: 'Edit product with variants', route: '/seller/product',
    path: (ids) => `/seller/product?id=${ids.product.tee}` },
  { id: 'f83-seller-product-edit-2', app: 'flutter', as: 'seller', section: SELLER, title: 'Edit product — variants', route: '/seller/product',
    actions: [{ scroll: 900 }] },
  { id: 'f83a-seller-import', app: 'flutter', as: 'seller', section: SELLER, title: 'Add products from a file', route: '/seller/import', path: () => '/seller/import' },
  { id: 'f83d-seller-stock-forecast', app: 'flutter', as: 'seller', section: SELLER, title: 'How long stock lasts', route: '/seller/stock-forecast', path: () => '/seller/stock-forecast' },
  { id: 'f83c-seller-ship-orders', app: 'flutter', as: 'seller', section: SELLER, title: 'Ship many orders at once', route: '/seller/ship-orders', path: () => '/seller/ship-orders' },
  { id: 'f83f-seller-bundles', app: 'flutter', as: 'seller', section: SELLER, title: 'Products sold together for less', route: '/seller/bundles', path: () => '/seller/bundles' },
  { id: 'f83g-seller-change-products', app: 'flutter', as: 'seller', section: SELLER, title: 'Hide, show or move several products', route: '/seller/change-products', path: () => '/seller/change-products' },
  { id: 'f83h-seller-change-products-2', app: 'flutter', as: 'seller', section: SELLER, title: 'Several products chosen', route: '/seller/change-products',
    actions: [{ check: 0 }, { check: 1 }] },
  { id: 'f83e-seller-shop-sections', app: 'flutter', as: 'seller', section: SELLER, title: 'Arrange the shop page', route: '/seller/shop-sections', path: () => '/seller/shop-sections' },
  { id: 'f83d-seller-news', app: 'flutter', as: 'seller', section: SELLER, title: 'Shop news to followers', route: '/seller/news', path: () => '/seller/news' },
  { id: 'f83b-seller-update-products', app: 'flutter', as: 'seller', section: SELLER, title: 'Change prices and stock from a file', route: '/seller/update-products', path: () => '/seller/update-products' },
  { id: 'f84-seller-profile-editor', app: 'flutter', as: 'seller', section: SELLER, title: 'Storefront profile editor', route: '/seller/profile', path: () => '/seller/profile' },
  { id: 'f85-seller-profile-editor-2', app: 'flutter', as: 'seller', section: SELLER, title: 'Storefront profile — shipping fee and policies', route: '/seller/profile',
    actions: [{ scroll: 900 }] },
  { id: 'f86-seller-chats', app: 'flutter', as: 'seller', section: SELLER, title: 'Shop chats (unread from a customer)', route: '/chats',
    path: () => '/chats?seller=true' },
  { id: 'f87-seller-returns', app: 'flutter', as: 'seller', section: SELLER, title: 'Shop returns (waiting)', route: '/returns',
    path: () => '/returns?seller=true' },

  // Flutter, admin.
  ...['Users', 'Products', 'Orders', 'Support', 'Refunds', 'Questions', 'Flash sales', 'Reports', 'Returns'].map((tab, index) => ({
    id: `f9${index}-admin-${tab.toLowerCase().replace(' ', '-')}`, app: 'flutter', as: 'admin', section: ADMIN, title: `Admin — ${tab}`, route: '/admin',
    path: () => '/admin', actions: [{ tab }],
  })),

  // Angular dashboard.
  { id: 'n01-login', app: 'dashboard', as: 'guest', section: DASHBOARD_SIGN_IN, title: 'Dashboard sign-in' },
  ...['Users', 'Products', 'Orders', 'Operations'].map((tab, index) => ({
    id: `n1${index}-admin-${tab.toLowerCase()}`, app: 'dashboard', as: 'admin', section: DASHBOARD_ADMIN,
    title: tab === 'Operations' ? 'Admin — Operations (monitoring, coupons, reported content, support, refunds, questions)' : `Admin — ${tab}`,
    actions: [{ section: tab }],
  })),
  { id: 'n14-admin-sales', app: 'dashboard', as: 'admin', section: DASHBOARD_ADMIN,
    title: 'Admin — Sales (daily GMV and orders, top sellers and products, commission, refunds)',
    actions: [{ section: 'Sales' }] },
  { id: 'n15-admin-users-search', app: 'dashboard', as: 'admin', section: DASHBOARD_ADMIN, title: 'Admin — users search ("seller")',
    actions: [{ section: 'Users' }, { search: 'seller' }], fullPage: false },
  { id: 'n16-admin-mobile', app: 'dashboard', as: 'admin', section: DASHBOARD_ADMIN, title: 'Admin — mobile layout',
    actions: [{ section: 'Users' }, { search: '' }, { viewport: [390, 844] }], fullPage: false },
  { id: 'n20-seller-ledger', app: 'dashboard', as: 'seller', section: DASHBOARD_SELLER, title: 'Seller — inventory movement ledger' },
];

/**
 * Route patterns declared with @TypedGoRoute in marketplace_routes.dart,
 * children joined to their parent ('/orders' + ':id' -> '/orders/:id').
 */
export function flutterRoutes(source) {
  const constants = Object.fromEntries(
    [...source.matchAll(/const\s+(\w+)\s*=\s*'([^']*)'\s*;/g)].map((m) => [m[1], m[2]]),
  );
  const pathOf = (raw) => {
    const value = raw.trim();
    if (value.startsWith("'")) return value.slice(1, -1);
    if (!(value in constants)) throw new Error(`unknown route path constant ${value}`);
    return constants[value];
  };
  const routes = [];
  let index = source.indexOf('@TypedGoRoute<');
  while (index >= 0) {
    const open = source.indexOf('(', index);
    let depth = 0;
    let close = open;
    for (; close < source.length; close++) {
      if (source[close] === '(') depth++;
      if (source[close] === ')' && --depth === 0) break;
    }
    const body = source.slice(open + 1, close);
    const childrenStart = body.indexOf('routes:');
    const own = childrenStart >= 0 ? body.slice(0, childrenStart) : body;
    const parent = pathOf(own.match(/path:\s*('[^']*'|\w+)/)[1]);
    routes.push(parent);
    if (childrenStart >= 0) {
      for (const child of body.slice(childrenStart).matchAll(/TypedGoRoute<\w+>\(\s*path:\s*('[^']*'|\w+)/g)) {
        routes.push(`${parent.replace(/\/$/, '')}/${pathOf(child[1])}`);
      }
    }
    index = source.indexOf('@TypedGoRoute<', close);
  }
  // Tabs of a stateful shell: the routes of every branch are top level.
  let shell = source.indexOf('@TypedStatefulShellRoute<');
  while (shell >= 0) {
    const open = source.indexOf('(', shell);
    let depth = 0;
    let close = open;
    for (; close < source.length; close++) {
      if (source[close] === '(') depth++;
      if (source[close] === ')' && --depth === 0) break;
    }
    for (const route of source.slice(open + 1, close).matchAll(/TypedGoRoute<\w+>\(\s*path:\s*('[^']*'|\w+)/g)) {
      routes.push(pathOf(route[1]));
    }
    shell = source.indexOf('@TypedStatefulShellRoute<', close);
  }
  return routes;
}

/** Routes with neither a screenshot nor a reason in UNCAPTURED_ROUTES. */
export function uncoveredRoutes(routes, screens = SCREENS, uncaptured = UNCAPTURED_ROUTES) {
  const captured = new Set(screens.filter((s) => s.app === 'flutter').map((s) => s.route));
  return routes.filter((route) => !captured.has(route) && !(route in uncaptured));
}

const escapeHtml = (text) =>
  String(text).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');

/**
 * The A4 book printed to PDF: a cover with contents, then two phone
 * screens or one dashboard screen per page. `image(entry)` gives each
 * <img> src; `meta.rows` are [label, html] pairs for the cover table.
 */
export function buildBookHtml(manifest, { title, subtitle, rows = [], note = '', image }) {
  const sections = [...new Set(manifest.map((entry) => entry.section))];
  let number = 0;
  const figure = (entry) =>
    `<figure><div class="frame"><img data-src="${escapeHtml(image(entry))}" alt="${escapeHtml(entry.title)}"></div>` +
    `<figcaption><b>${++number}. ${escapeHtml(entry.title)}</b><span>${escapeHtml(entry.url ?? '')}</span></figcaption></figure>`;
  const count = (n) => `${n} ${n === 1 ? 'screen' : 'screens'}`;

  let body = `<section class="cover"><div class="badge">UI screenshot catalogue</div>
    <h1>${escapeHtml(title)}</h1><p class="sub">${escapeHtml(subtitle)}</p>
    <table>${rows.map(([label, html]) => `<tr><th>${escapeHtml(label)}</th><td>${html}</td></tr>`).join('')}</table>
    <h2>Contents</h2><ol class="toc">${sections
      .map((s) => `<li>${escapeHtml(s)} <span>${count(manifest.filter((e) => e.section === s).length)}</span></li>`)
      .join('')}</ol><p class="note">${escapeHtml(note)}</p></section>`;
  for (const section of sections) {
    const entries = manifest.filter((entry) => entry.section === section);
    const phones = entries.filter((entry) => !entry.wide);
    for (let i = 0; i < phones.length; i += 2) {
      body += `<section class="page"><header>${escapeHtml(section)}</header><div class="row">${phones
        .slice(i, i + 2)
        .map(figure)
        .join('')}</div></section>`;
    }
    for (const entry of entries.filter((e) => e.wide)) {
      body += `<section class="page wide"><header>${escapeHtml(section)}</header>${figure(entry)}</section>`;
    }
  }
  return `<!doctype html><html><head><meta charset="utf-8"><style>${BOOK_CSS}</style></head><body>${body}</body></html>`;
}

const BOOK_CSS = `
@page { size: A4; margin: 0; }
* { box-sizing: border-box; }
body { margin: 0; font-family: 'Segoe UI', 'Leelawadee UI', 'Noto Sans Thai', sans-serif; color: #1f2937; }
section { width: 210mm; height: 297mm; padding: 12mm 12mm 10mm; page-break-after: always; overflow: hidden; position: relative; }
header { font-size: 9pt; font-weight: 700; letter-spacing: .08em; text-transform: uppercase; color: #b91c1c; border-bottom: 1.5px solid #fecaca; padding-bottom: 2mm; margin-bottom: 5mm; }
.row { display: flex; gap: 8mm; justify-content: center; }
figure { margin: 0; display: flex; flex-direction: column; align-items: center; }
.row figure { width: 85mm; }
.frame { border: 1px solid #d1d5db; border-radius: 4mm; overflow: hidden; box-shadow: 0 1mm 3mm #0002; background: #fff; }
.row img { width: 85mm; display: block; }
.wide .frame { max-width: 186mm; }
.wide img { display: block; max-width: 186mm; max-height: 245mm; }
figcaption { margin-top: 3mm; text-align: center; font-size: 9.5pt; line-height: 1.35; }
figcaption span { display: block; font-family: Consolas, monospace; font-size: 7.5pt; color: #6b7280; word-break: break-all; }
.cover { padding: 28mm 22mm; background: linear-gradient(160deg, #fff5f5 0%, #fff 45%); }
.badge { display: inline-block; background: linear-gradient(90deg, #dc2626, #9d174d); color: #fff; font-weight: 700; font-size: 9pt; padding: 1.5mm 4mm; border-radius: 10mm; letter-spacing: .06em; text-transform: uppercase; }
.cover h1 { font-size: 28pt; margin: 8mm 0 2mm; color: #111827; }
.sub { font-size: 12pt; color: #6b7280; margin: 0 0 10mm; }
.cover table { border-collapse: collapse; font-size: 9.5pt; width: 100%; }
.cover th { text-align: left; width: 38mm; vertical-align: top; padding: 2mm 3mm 2mm 0; color: #9d174d; }
.cover td { padding: 2mm 0; border-bottom: 1px solid #f3f4f6; }
code { font-family: Consolas, monospace; font-size: 8.5pt; background: #f3f4f6; padding: 0 1mm; border-radius: 1mm; }
.cover h2 { margin: 10mm 0 3mm; font-size: 14pt; }
.toc { font-size: 11pt; line-height: 1.9; padding-left: 6mm; }
.toc span { color: #6b7280; font-size: 9pt; margin-left: 2mm; }
.note { font-size: 9pt; color: #6b7280; margin-top: 8mm; }
.pn { position: absolute; bottom: 5mm; right: 12mm; font-size: 8pt; color: #9ca3af; }`;
