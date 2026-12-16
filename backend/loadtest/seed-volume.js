// mongosh script for the DISPOSABLE load-test database only: grows the
// catalog and the order history to realistic sizes so paging, counting,
// search and report queries are measured against volume, not ten rows.
//
// It clones real documents the API created (so field names and types match)
// rather than building them by hand, and never runs through the use cases:
// stock, ledger and payments are not kept consistent for these copies. Never
// run it against a database anyone uses. backend/scripts/perf-run.ps1 runs it
// inside the load stack's mongo container.
//
//   mongosh ecommerce_load --eval "const MODE='products', COUNT=50000" seed-volume.js
//   mongosh ecommerce_load --eval "const MODE='orders', COUNT=200000" seed-volume.js

/* global db, ObjectId, Long, MODE, COUNT, print */
const BATCH = 2000;
const DAY = 24 * 60 * 60 * 1000;
const now = Date.now();
const words = [
  'Wireless', 'Lamp', 'Desk', 'Cotton', 'Shirt', 'Coffee', 'Beans', 'Running', 'Shoes',
  'Speaker', 'Keyboard', 'Serum', 'Rice', 'Watch', 'Bag', 'Bottle', 'Chair', 'Pillow',
];
const categories = ['Electronics', 'Fashion', 'Food', 'Sports', 'Beauty'];

function pick(list, index) {
  return list[index % list.length];
}

function seedProducts(count) {
  // The oldest product: the template the runner created (findOne's second
  // argument is a projection, so sort with find).
  const template = db.products.find().sort({ created_at: 1 }).limit(1).next();
  if (!template) throw new Error('No product to clone: create one through the API first.');
  let batch = [];
  for (let index = 0; index < count; index++) {
    const price = 49 + ((index * 37) % 9950);
    const created = new Date(now - (index % 365) * DAY - (index % 1440) * 60000);
    batch.push({
      ...template,
      _id: new ObjectId(),
      name: `${pick(words, index)} ${pick(words, index * 7 + 3)} ${index}`,
      description: `Volume seed product ${index} for load testing.`,
      price,
      price_satang: Long.fromNumber(price * 100),
      stock: 1 + (index % 200),
      category: pick(categories, index),
      rating_average: (index % 50) / 10,
      rating_count: Long.fromNumber(index % 300),
      sold_count: Long.fromNumber((index * 13) % 5000),
      unique_view_count: Long.fromNumber((index * 7) % 20000),
      created_at: created,
      updated_at: created,
    });
    if (batch.length === BATCH) {
      db.products.insertMany(batch, { ordered: false });
      batch = [];
    }
  }
  if (batch.length) db.products.insertMany(batch, { ordered: false });
}

function seedOrders(count) {
  const templates = db.orders.find({ payment_status: 'paid' }).limit(50).toArray();
  if (!templates.length) throw new Error('No paid order to clone: run the checkout scenario first.');
  // Spread the copies over many customers so per-customer queries stay selective.
  const customers = Array.from({ length: 2000 }, () => new ObjectId());
  let batch = [];
  for (let index = 0; index < count; index++) {
    const template = templates[index % templates.length];
    const paid = new Date(now - (index % 365) * DAY - (index % 1440) * 60000);
    const copy = {
      ...template,
      _id: new ObjectId(),
      customer_id: customers[index % customers.length],
      created_at: paid,
      updated_at: paid,
      paid_at: paid,
    };
    delete copy.idempotency_key;
    delete copy.checkout_id;
    batch.push(copy);
    if (batch.length === BATCH) {
      db.orders.insertMany(batch, { ordered: false });
      batch = [];
    }
  }
  if (batch.length) db.orders.insertMany(batch, { ordered: false });
}

const started = Date.now();
if (MODE === 'products') seedProducts(COUNT);
else if (MODE === 'orders') seedOrders(COUNT);
else throw new Error(`Unknown MODE ${MODE}`);
print(`seeded ${COUNT} ${MODE} in ${Date.now() - started} ms; products=${db.products.estimatedDocumentCount()} orders=${db.orders.estimatedDocumentCount()}`);
