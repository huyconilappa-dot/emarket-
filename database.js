const Database = require("better-sqlite3");
const path = require("path");
const db = new Database(path.join(__dirname, "emarket.db"));
db.pragma("journal_mode = WAL");
db.pragma("foreign_keys = ON");

db.exec(`
CREATE TABLE IF NOT EXISTS users (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  username TEXT UNIQUE NOT NULL, password TEXT NOT NULL,
  fullname TEXT NOT NULL,
  role TEXT NOT NULL CHECK(role IN ('admin','manager','cashier','warehouse','accountant')),
  active INTEGER DEFAULT 1,
  created_at TEXT DEFAULT (datetime('now','localtime'))
);
CREATE TABLE IF NOT EXISTS categories (
  id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, description TEXT
);
CREATE TABLE IF NOT EXISTS suppliers (
  id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL,
  phone TEXT, address TEXT, email TEXT
);
CREATE TABLE IF NOT EXISTS warehouses (
  id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, address TEXT
);
CREATE TABLE IF NOT EXISTS products (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  barcode TEXT UNIQUE NOT NULL, name TEXT NOT NULL,
  category_id INTEGER REFERENCES categories(id),
  supplier_id INTEGER REFERENCES suppliers(id),
  unit TEXT DEFAULT 'cái',
  cost_price REAL DEFAULT 0, sell_price REAL DEFAULT 0, vat REAL DEFAULT 0,
  expiry_date TEXT, min_stock INTEGER DEFAULT 5, max_stock INTEGER DEFAULT 1000,
  active INTEGER DEFAULT 1,
  created_at TEXT DEFAULT (datetime('now','localtime'))
);
CREATE TABLE IF NOT EXISTS inventory (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  product_id INTEGER NOT NULL REFERENCES products(id),
  warehouse_id INTEGER NOT NULL REFERENCES warehouses(id),
  quantity INTEGER DEFAULT 0,
  UNIQUE(product_id, warehouse_id)
);
CREATE TABLE IF NOT EXISTS customer_types (
  id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, discount_percent REAL DEFAULT 0
);
CREATE TABLE IF NOT EXISTS customers (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  code TEXT UNIQUE NOT NULL, fullname TEXT NOT NULL,
  phone TEXT, email TEXT, address TEXT,
  customer_type_id INTEGER REFERENCES customer_types(id),
  loyalty_card TEXT, loyalty_points INTEGER DEFAULT 0, total_spent REAL DEFAULT 0,
  created_at TEXT DEFAULT (datetime('now','localtime'))
);
CREATE TABLE IF NOT EXISTS customer_prices (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  customer_id INTEGER NOT NULL REFERENCES customers(id),
  product_id INTEGER NOT NULL REFERENCES products(id),
  price REAL NOT NULL,
  UNIQUE(customer_id, product_id)
);
CREATE TABLE IF NOT EXISTS orders (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  order_code TEXT UNIQUE NOT NULL,
  customer_id INTEGER REFERENCES customers(id),
  user_id INTEGER REFERENCES users(id),
  order_type TEXT NOT NULL CHECK(order_type IN ('online','pos')),
  status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','processing','completed','cancelled')),
  subtotal REAL DEFAULT 0, discount REAL DEFAULT 0, total REAL DEFAULT 0,
  payment_method TEXT DEFAULT 'COD', note TEXT,
  created_at TEXT DEFAULT (datetime('now','localtime')),
  updated_at TEXT DEFAULT (datetime('now','localtime'))
);
CREATE TABLE IF NOT EXISTS order_items (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  order_id INTEGER NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
  product_id INTEGER NOT NULL REFERENCES products(id),
  product_name TEXT NOT NULL, quantity INTEGER NOT NULL,
  unit_price REAL NOT NULL, total_price REAL NOT NULL
);
CREATE TABLE IF NOT EXISTS purchase_orders (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  po_code TEXT UNIQUE NOT NULL,
  supplier_id INTEGER REFERENCES suppliers(id),
  user_id INTEGER REFERENCES users(id),
  warehouse_id INTEGER REFERENCES warehouses(id),
  status TEXT DEFAULT 'completed', total REAL DEFAULT 0, note TEXT,
  created_at TEXT DEFAULT (datetime('now','localtime'))
);
CREATE TABLE IF NOT EXISTS purchase_order_items (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  po_id INTEGER NOT NULL REFERENCES purchase_orders(id) ON DELETE CASCADE,
  product_id INTEGER NOT NULL REFERENCES products(id),
  quantity INTEGER NOT NULL, unit_cost REAL NOT NULL
);
CREATE TABLE IF NOT EXISTS stock_movements (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  product_id INTEGER NOT NULL REFERENCES products(id),
  warehouse_id INTEGER NOT NULL REFERENCES warehouses(id),
  type TEXT NOT NULL CHECK(type IN ('import','export','adjust')),
  quantity INTEGER NOT NULL, ref_type TEXT, ref_id INTEGER, note TEXT,
  created_at TEXT DEFAULT (datetime('now','localtime'))
);
CREATE TABLE IF NOT EXISTS promotions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  code TEXT UNIQUE NOT NULL, description TEXT,
  discount_type TEXT NOT NULL CHECK(discount_type IN ('percent','fixed')),
  discount_value REAL NOT NULL, min_order_value REAL DEFAULT 0, max_discount REAL,
  usage_limit INTEGER, used_count INTEGER DEFAULT 0,
  start_date TEXT, end_date TEXT, active INTEGER DEFAULT 1,
  created_at TEXT DEFAULT (datetime('now','localtime'))
);
CREATE TABLE IF NOT EXISTS promo_usages (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  promo_id INTEGER NOT NULL REFERENCES promotions(id),
  customer_id INTEGER NOT NULL REFERENCES customers(id),
  order_id INTEGER,
  created_at TEXT DEFAULT (datetime('now','localtime')),
  UNIQUE(promo_id, customer_id)
);
`);

try {
  db.exec("ALTER TABLE customers ADD COLUMN password TEXT");
} catch {}
try {
  db.exec("ALTER TABLE products ADD COLUMN discount_percent REAL DEFAULT 0");
} catch {}
try {
  db.exec("ALTER TABLE products ADD COLUMN is_hot INTEGER DEFAULT 0");
} catch {}
try {
  db.exec("ALTER TABLE orders ADD COLUMN promo_code TEXT");
} catch {}
try {
  db.exec("ALTER TABLE orders ADD COLUMN promo_discount REAL DEFAULT 0");
} catch {}
try {
  db.exec('ALTER TABLE orders ADD COLUMN payment_status TEXT DEFAULT "unpaid"');
} catch {}
module.exports = db;
