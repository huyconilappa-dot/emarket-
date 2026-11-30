#!/bin/bash
set -e

mkdir -p routes middleware public/css public/js

# ============ package.json ============
cat > package.json << 'FILE_END'
{
  "name": "emarket",
  "version": "1.0.0",
  "main": "server.js",
  "scripts": { "start": "node server.js", "seed": "node seed.js" },
  "dependencies": {
    "bcryptjs": "^2.4.3",
    "better-sqlite3": "^9.4.3",
    "cors": "^2.8.5",
    "express": "^4.18.2",
    "jsonwebtoken": "^9.0.2"
  }
}
FILE_END

# ============ database.js ============
cat > database.js << 'FILE_END'
const Database = require('better-sqlite3');
const path = require('path');
const db = new Database(path.join(__dirname, 'emarket.db'));
db.pragma('journal_mode = WAL');
db.pragma('foreign_keys = ON');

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

try { db.exec('ALTER TABLE customers ADD COLUMN password TEXT'); } catch {}
try { db.exec('ALTER TABLE products ADD COLUMN discount_percent REAL DEFAULT 0'); } catch {}
try { db.exec('ALTER TABLE products ADD COLUMN is_hot INTEGER DEFAULT 0'); } catch {}
try { db.exec('ALTER TABLE orders ADD COLUMN promo_code TEXT'); } catch {}
try { db.exec('ALTER TABLE orders ADD COLUMN promo_discount REAL DEFAULT 0'); } catch {}

module.exports = db;
FILE_END

# ============ seed.js ============
cat > seed.js << 'FILE_END'
const db = require('./database');
const bcrypt = require('bcryptjs');

if (db.prepare('SELECT COUNT(*) c FROM users').get().c > 0) {
  console.log('DB đã có dữ liệu. Xóa emarket.db rồi chạy lại để reset.'); process.exit(0);
}
const hash = p => bcrypt.hashSync(p, 10);

const iU = db.prepare('INSERT INTO users (username,password,fullname,role) VALUES (?,?,?,?)');
iU.run('admin', hash('admin123'), 'Quản trị viên', 'admin');
iU.run('manager', hash('manager123'), 'Quản lý siêu thị', 'manager');
iU.run('cashier', hash('cashier123'), 'Nguyễn Văn Thu Ngân', 'cashier');
iU.run('warehouse', hash('warehouse123'), 'Trần Thị Kho', 'warehouse');
iU.run('accountant', hash('accountant123'), 'Lê Văn Kế Toán', 'accountant');

const iC = db.prepare('INSERT INTO categories (name,description) VALUES (?,?)');
[['Thực phẩm khô','Gạo mì đường'],['Đồ uống','Nước ngọt bia'],['Sữa & bánh kẹo','Sữa bánh'],
 ['Hóa mỹ phẩm','Dầu gội xà phòng'],['Gia vị','Nước mắm tương'],
 ['Rau củ quả','Rau củ tươi'],['Thực phẩm tươi sống','Thịt cá trứng']]
 .forEach(c => iC.run(c[0], c[1]));

const iS = db.prepare('INSERT INTO suppliers (name,phone,address,email) VALUES (?,?,?,?)');
[['Công ty Vissan','0281234567','TP.HCM','vissan@vn'],
 ['Công ty Vinamilk','0282345678','TP.HCM','vinamilk@vn'],
 ['Công ty Unilever','0283456789','TP.HCM','unilever@vn'],
 ['Công ty Acecook','0284567890','TP.HCM','acecook@vn'],
 ['Công ty Masan','0285678901','TP.HCM','masan@vn']]
 .forEach(s => iS.run(...s));

const iW = db.prepare('INSERT INTO warehouses (name,address) VALUES (?,?)');
iW.run('Kho Quận 1','Quận 1, TP.HCM');
iW.run('Kho Quận 7','Quận 7, TP.HCM');
iW.run('Kho Trung tâm','Bình Thạnh, TP.HCM');

const iCT = db.prepare('INSERT INTO customer_types (name,discount_percent) VALUES (?,?)');
[['Khách thường',0],['Khách thân thiết',5],['Khách VIP',10],['Khách sỉ',15]]
 .forEach(t => iCT.run(t[0], t[1]));

// 30 sản phẩm: [barcode,name,cat,sup,unit,cost,sell,vat,expiry,min,max,discount,hot]
const P = [
  ['8935006510012','Gạo ST25 túi 5kg',1,5,'túi',150000,180000,0,'2027-12-31',10,500,10,1],
  ['8935006510029','Mì Hảo Hảo gói',1,4,'gói',3500,4500,0,'2027-06-30',50,2000,0,0],
  ['8935006510036','Đường Biên Hòa 1kg',1,5,'gói',18000,22000,0,'2027-08-31',30,800,0,0],
  ['8935006510043','Dầu ăn Tường An 1L',1,5,'chai',40000,48000,0,'2027-09-30',20,600,5,0],
  ['8935006510050','Mì chính Ajinomoto 400g',1,5,'gói',22000,28000,0,'2027-09-30',20,500,0,0],
  ['8935006510067','Nước ngọt Coca 1.5L',2,3,'chai',15000,20000,0,'2027-11-30',25,700,10,1],
  ['8935006510074','Bia Tiger lon 330ml',2,3,'lon',14000,18000,0,'2027-07-31',30,900,0,0],
  ['8935006510081','Nước suối Aquafina 500ml',2,3,'chai',4000,6000,0,'2027-12-31',100,3000,0,0],
  ['8935006510098','Trà xanh 0 độ 500ml',2,3,'chai',8000,10000,0,'2027-10-31',40,1000,15,0],
  ['8935006510104','Cà phê G7 hộp 18 gói',2,5,'hộp',38000,45000,0,'2027-09-30',15,400,0,0],
  ['8935006510111','Sữa tươi Vinamilk 1L',3,2,'hộp',26000,32000,0,'2027-03-31',40,1000,0,1],
  ['8935006510128','Bánh Chocopie hộp 12c',3,2,'hộp',45000,55000,0,'2027-05-31',15,400,10,0],
  ['8935006510135','Sữa chua Vinamilk lốc 4',3,2,'lốc',24000,28000,0,'2027-04-30',20,500,0,0],
  ['8935006510142','Bánh mì Sandwich',3,4,'gói',15000,22000,0,'2027-04-30',15,300,0,0],
  ['8935006510159','Sữa đặc Ông Thọ 380g',3,2,'hộp',21000,25000,0,'2027-08-31',30,600,5,0],
  ['8935006510166','Dầu gội Clear 400ml',4,3,'chai',75000,95000,0,'2028-01-31',10,300,15,1],
  ['8935006510173','Xà phòng Lifebuoy 90g',4,3,'cái',12000,16000,0,'2028-02-28',20,500,0,0],
  ['8935006510180','Kem đánh răng P/S 180g',4,3,'tuýp',22000,28000,0,'2028-03-31',20,500,0,0],
  ['8935006510197','Bột giặt Omo 3kg',4,3,'túi',120000,145000,0,'2028-06-30',10,300,5,0],
  ['8935006510203','Nước mắm Nam Ngư 500ml',5,5,'chai',30000,38000,0,'2027-10-31',20,500,0,0],
  ['8935006510210','Tương ớt Chinsu 250g',5,5,'chai',18000,24000,0,'2027-08-31',25,600,0,1],
  ['8935006510227','Hạt nêm Knorr 400g',5,5,'gói',26000,32000,0,'2027-09-30',20,500,0,0],
  ['8935006510234','Dầu hào Maggi 350g',5,5,'chai',28000,35000,0,'2027-10-31',20,400,10,0],
  ['8935006510241','Cà chua Đà Lạt 500g',6,1,'gói',14000,18000,0,'2027-03-31',20,200,0,1],
  ['8935006510258','Táo Envy 1kg',6,1,'kg',72000,89000,0,'2027-05-31',10,100,10,0],
  ['8935006510265','Cải xanh 500g',6,1,'gói',9000,12000,0,'2027-03-31',15,150,0,0],
  ['8935006510272','Cà rốt Đà Lạt 500g',6,1,'gói',11000,15000,0,'2027-04-30',15,150,0,0],
  ['8935006510289','Thịt ba chỉ heo 500g',7,1,'gói',80000,95000,0,'2027-03-31',10,80,0,1],
  ['8935006510296','Cá hồi phi lê 300g',7,1,'gói',120000,145000,0,'2027-03-31',8,60,15,0],
  ['8935006510302','Trứng gà ta hộp 10 quả',7,1,'hộp',28000,35000,0,'2027-04-30',20,150,0,0]
];
const iP = db.prepare(`INSERT INTO products (barcode,name,category_id,supplier_id,unit,
  cost_price,sell_price,vat,expiry_date,min_stock,max_stock,discount_percent,is_hot)
  VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)`);
const iI = db.prepare('INSERT INTO inventory (product_id,warehouse_id,quantity) VALUES (?,?,?)');
P.forEach(p => {
  const r = iP.run(...p); const pid = r.lastInsertRowid;
  iI.run(pid, 1, 80 + Math.floor(Math.random()*50));
  iI.run(pid, 2, 40 + Math.floor(Math.random()*30));
  iI.run(pid, 3, 150 + Math.floor(Math.random()*100));
});

const iCu = db.prepare(`INSERT INTO customers (code,fullname,phone,password,email,address,
  customer_type_id,loyalty_card,loyalty_points,total_spent) VALUES (?,?,?,?,?,?,?,?,?,?)`);
const cpw = hash('123456');
iCu.run('KH001','Nguyễn Văn A','0901234567',cpw,'a@email.com','Q1, TP.HCM',2,'LT001',120,1200000);
iCu.run('KH002','Trần Thị B','0902345678',cpw,'b@email.com','Q2, TP.HCM',1,null,0,0);
iCu.run('KH003','Lê Văn C','0903456789',cpw,'c@email.com','Q3, TP.HCM',3,'LT003',350,3500000);
iCu.run('KH004','Phạm Thị D','0904567890',cpw,'d@email.com','Q4, TP.HCM',1,null,0,0);
iCu.run('KH005','Hoàng Văn E','0905678901',cpw,'e@email.com','Q5, TP.HCM',2,'LT005',80,800000);

const iPr = db.prepare(`INSERT INTO promotions (code,description,discount_type,
  discount_value,min_order_value,max_discount,usage_limit,start_date,end_date)
  VALUES (?,?,?,?,?,?,?,?,?)`);
iPr.run('WELCOME10','Giảm 10% khách mới','percent',10,100000,50000,100,'2026-01-01','2026-12-31');
iPr.run('SHIP30K','Giảm 30.000đ','fixed',30000,200000,null,500,'2026-01-01','2026-12-31');
iPr.run('VIP20','VIP giảm 20%','percent',20,500000,200000,50,'2026-01-01','2026-12-31');

const iCp = db.prepare('INSERT INTO customer_prices (customer_id,product_id,price) VALUES (?,?,?)');
iCp.run(3, 1, 165000);
iCp.run(3, 2, 4000);

console.log('✅ Seed OK: 30 sản phẩm, 7 danh mục, 3 promotions');
console.log('👨‍💼 admin/admin123 · manager/manager123 · cashier/cashier123');
console.log('👤 Khách: 0901234567/123456');
FILE_END

# ============ middleware/auth.js ============
cat > middleware/auth.js << 'FILE_END'
const jwt = require('jsonwebtoken');
const SECRET = 'emarket-secret-key-2026';

function auth(req, res, next) {
  const h = req.headers.authorization;
  if (!h || !h.startsWith('Bearer ')) return res.status(401).json({ error: 'Chưa đăng nhập' });
  try { req.user = jwt.verify(h.split(' ')[1], SECRET); next(); }
  catch { res.status(401).json({ error: 'Token không hợp lệ' }); }
}

function requireRole(...roles) {
  return (req, res, next) => {
    if (!req.user) return res.status(401).json({ error: 'Chưa đăng nhập' });
    if (!roles.includes(req.user.role)) return res.status(403).json({ error: 'Không có quyền' });
    next();
  };
}

function optionalAuth(req, res, next) {
  const h = req.headers.authorization;
  if (h && h.startsWith('Bearer ')) {
    try { req.user = jwt.verify(h.split(' ')[1], SECRET); } catch {}
  }
  next();
}

module.exports = { auth, requireRole, optionalAuth, SECRET };
FILE_END

# ============ routes/auth.js ============
cat > routes/auth.js << 'FILE_END'
const express = require('express');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const db = require('../database');
const { SECRET, auth } = require('../middleware/auth');
const router = express.Router();

router.post('/login', (req, res) => {
  const { username, password } = req.body;
  if (!username || !password) return res.status(401).json({ error: 'Vui lòng nhập đầy đủ' });
  const id = username.trim();

  const u = db.prepare('SELECT * FROM users WHERE username=? AND active=1').get(id);
  if (u && bcrypt.compareSync(password, u.password)) {
    const token = jwt.sign(
      { id: u.id, username: u.username, fullname: u.fullname, role: u.role, type: 'staff' },
      SECRET, { expiresIn: '12h' });
    return res.json({
      token,
      user: { id: u.id, username: u.username, fullname: u.fullname, role: u.role, type: 'staff' },
      redirect: '/dashboard.html'
    });
  }

  const c = db.prepare('SELECT * FROM customers WHERE (phone=? OR email=?) AND password IS NOT NULL').get(id, id);
  if (c && bcrypt.compareSync(password, c.password)) {
    const token = jwt.sign(
      { id: c.id, username: c.phone, fullname: c.fullname, role: 'customer', type: 'customer' },
      SECRET, { expiresIn: '7d' });
    return res.json({
      token,
      user: { id: c.id, username: c.phone, fullname: c.fullname, phone: c.phone,
        role: 'customer', type: 'customer',
        loyalty_points: c.loyalty_points, loyalty_card: c.loyalty_card },
      redirect: '/shop.html'
    });
  }

  res.status(401).json({ error: 'Sai tài khoản hoặc mật khẩu' });
});

router.post('/register', (req, res) => {
  const { fullname, phone, password, email, address } = req.body;
  if (!fullname || !phone || !password) return res.status(400).json({ error: 'Thiếu thông tin' });
  const cp = String(phone).replace(/\s/g, '');
  if (!/^0\d{9,10}$/.test(cp)) return res.status(400).json({ error: 'SĐT không hợp lệ' });
  if (password.length < 6) return res.status(400).json({ error: 'Mật khẩu ≥ 6 ký tự' });

  const ex = db.prepare('SELECT * FROM customers WHERE phone=?').get(cp);
  if (ex) {
    if (ex.password) return res.status(400).json({ error: 'SĐT đã đăng ký' });
    db.prepare('UPDATE customers SET password=?, fullname=?, email=?, address=? WHERE id=?')
      .run(bcrypt.hashSync(password, 10), fullname.trim(),
        email || ex.email || null, address || ex.address || null, ex.id);
    return res.json({ message: 'OK', customer_id: ex.id });
  }
  const cnt = db.prepare('SELECT COUNT(*) c FROM customers').get().c;
  const code = 'KH' + String(cnt + 1).padStart(3, '0');
  const r = db.prepare(`INSERT INTO customers (code,fullname,phone,password,email,address,customer_type_id)
    VALUES (?,?,?,?,?,?,1)`).run(code, fullname.trim(), cp, bcrypt.hashSync(password, 10),
    email || null, address || null);
  res.json({ message: 'OK', customer_id: r.lastInsertRowid });
});

router.post('/change-password', auth, (req, res) => {
  if (req.user.type === 'customer') return res.status(400).json({ error: 'Dùng API riêng' });
  const { oldPassword, newPassword } = req.body;
  const u = db.prepare('SELECT * FROM users WHERE id=?').get(req.user.id);
  if (!u || !bcrypt.compareSync(oldPassword, u.password)) return res.status(400).json({ error: 'MK cũ sai' });
  if (!newPassword || newPassword.length < 6) return res.status(400).json({ error: 'MK mới ≥ 6 ký tự' });
  db.prepare('UPDATE users SET password=? WHERE id=?').run(bcrypt.hashSync(newPassword, 10), req.user.id);
  res.json({ message: 'OK' });
});

router.post('/customer/change-password', auth, (req, res) => {
  if (req.user.type !== 'customer') return res.status(400).json({ error: 'Chỉ khách' });
  const { oldPassword, newPassword } = req.body;
  const c = db.prepare('SELECT * FROM customers WHERE id=?').get(req.user.id);
  if (!c || !c.password || !bcrypt.compareSync(oldPassword, c.password)) return res.status(400).json({ error: 'MK cũ sai' });
  if (!newPassword || newPassword.length < 6) return res.status(400).json({ error: 'MK mới ≥ 6 ký tự' });
  db.prepare('UPDATE customers SET password=? WHERE id=?').run(bcrypt.hashSync(newPassword, 10), req.user.id);
  res.json({ message: 'OK' });
});

router.get('/me', auth, (req, res) => {
  if (req.user.type !== 'customer') return res.status(400).json({ error: 'Chỉ khách' });
  const c = db.prepare(`SELECT id,code,fullname,phone,email,address,loyalty_card,loyalty_points,total_spent
    FROM customers WHERE id=?`).get(req.user.id);
  if (!c) return res.status(404).json({ error: 'Không tìm thấy' });
  res.json(c);
});

module.exports = router;
FILE_END

# ============ routes/users.js ============
cat > routes/users.js << 'FILE_END'
const express = require('express');
const bcrypt = require('bcryptjs');
const db = require('../database');
const { auth, requireRole } = require('../middleware/auth');
const router = express.Router();

router.get('/', auth, requireRole('admin','manager'), (req, res) => {
  res.json(db.prepare('SELECT id,username,fullname,role,active,created_at FROM users ORDER BY id').all());
});
router.post('/', auth, requireRole('admin'), (req, res) => {
  const { username, password, fullname, role } = req.body;
  if (!username || !password || !fullname || !role) return res.status(400).json({ error: 'Thiếu TT' });
  try {
    const r = db.prepare('INSERT INTO users (username,password,fullname,role) VALUES (?,?,?,?)')
      .run(username, bcrypt.hashSync(password, 10), fullname, role);
    res.json({ id: r.lastInsertRowid });
  } catch (e) { res.status(400).json({ error: e.message }); }
});
router.put('/:id', auth, requireRole('admin'), (req, res) => {
  const { fullname, role, active } = req.body;
  db.prepare('UPDATE users SET fullname=?, role=?, active=? WHERE id=?')
    .run(fullname, role, active ? 1 : 0, req.params.id);
  res.json({ message: 'OK' });
});
router.post('/:id/reset-password', auth, requireRole('admin'), (req, res) => {
  const { password } = req.body;
  if (!password || password.length < 6) return res.status(400).json({ error: 'MK ≥ 6 ký tự' });
  db.prepare('UPDATE users SET password=? WHERE id=?').run(bcrypt.hashSync(password, 10), req.params.id);
  res.json({ message: 'OK' });
});
router.delete('/:id', auth, requireRole('admin'), (req, res) => {
  if (Number(req.params.id) === req.user.id) return res.status(400).json({ error: 'Không tự xóa mình' });
  db.prepare('UPDATE users SET active=0 WHERE id=?').run(req.params.id);
  res.json({ message: 'OK' });
});
module.exports = router;
FILE_END

# ============ routes/categories.js ============
cat > routes/categories.js << 'FILE_END'
const express = require('express');
const db = require('../database');
const { auth, requireRole } = require('../middleware/auth');
const router = express.Router();

router.get('/', auth, (req, res) => res.json(db.prepare('SELECT * FROM categories ORDER BY id').all()));
router.post('/', auth, requireRole('admin','manager','warehouse'), (req, res) => {
  const { name, description } = req.body;
  if (!name) return res.status(400).json({ error: 'Thiếu tên' });
  const r = db.prepare('INSERT INTO categories (name,description) VALUES (?,?)').run(name, description||null);
  res.json({ id: r.lastInsertRowid });
});
router.put('/:id', auth, requireRole('admin','manager','warehouse'), (req, res) => {
  const { name, description } = req.body;
  db.prepare('UPDATE categories SET name=?, description=? WHERE id=?').run(name, description||null, req.params.id);
  res.json({ message: 'OK' });
});
router.delete('/:id', auth, requireRole('admin','manager'), (req, res) => {
  const used = db.prepare('SELECT COUNT(*) c FROM products WHERE category_id=?').get(req.params.id).c;
  if (used) return res.status(400).json({ error: 'Đang được dùng' });
  db.prepare('DELETE FROM categories WHERE id=?').run(req.params.id);
  res.json({ message: 'OK' });
});
module.exports = router;
FILE_END

# ============ routes/suppliers.js ============
cat > routes/suppliers.js << 'FILE_END'
const express = require('express');
const db = require('../database');
const { auth, requireRole } = require('../middleware/auth');
const router = express.Router();

router.get('/', auth, (req, res) => res.json(db.prepare('SELECT * FROM suppliers ORDER BY id').all()));
router.post('/', auth, requireRole('admin','manager','warehouse'), (req, res) => {
  const { name, phone, address, email } = req.body;
  if (!name) return res.status(400).json({ error: 'Thiếu tên' });
  const r = db.prepare('INSERT INTO suppliers (name,phone,address,email) VALUES (?,?,?,?)')
    .run(name, phone||null, address||null, email||null);
  res.json({ id: r.lastInsertRowid });
});
router.put('/:id', auth, requireRole('admin','manager','warehouse'), (req, res) => {
  const { name, phone, address, email } = req.body;
  db.prepare('UPDATE suppliers SET name=?, phone=?, address=?, email=? WHERE id=?')
    .run(name, phone||null, address||null, email||null, req.params.id);
  res.json({ message: 'OK' });
});
router.delete('/:id', auth, requireRole('admin','manager'), (req, res) => {
  const used = db.prepare('SELECT COUNT(*) c FROM products WHERE supplier_id=?').get(req.params.id).c;
  if (used) return res.status(400).json({ error: 'Đang được dùng' });
  db.prepare('DELETE FROM suppliers WHERE id=?').run(req.params.id);
  res.json({ message: 'OK' });
});
module.exports = router;
FILE_END

# ============ routes/warehouses.js ============
cat > routes/warehouses.js << 'FILE_END'
const express = require('express');
const db = require('../database');
const { auth, requireRole } = require('../middleware/auth');
const router = express.Router();

router.get('/', auth, (req, res) => res.json(db.prepare('SELECT * FROM warehouses ORDER BY id').all()));
router.post('/', auth, requireRole('admin','manager'), (req, res) => {
  const { name, address } = req.body;
  if (!name) return res.status(400).json({ error: 'Thiếu tên' });
  const r = db.prepare('INSERT INTO warehouses (name,address) VALUES (?,?)').run(name, address||null);
  res.json({ id: r.lastInsertRowid });
});
router.put('/:id', auth, requireRole('admin','manager'), (req, res) => {
  const { name, address } = req.body;
  db.prepare('UPDATE warehouses SET name=?, address=? WHERE id=?').run(name, address||null, req.params.id);
  res.json({ message: 'OK' });
});
router.delete('/:id', auth, requireRole('admin'), (req, res) => {
  const used = db.prepare('SELECT COUNT(*) c FROM inventory WHERE warehouse_id=? AND quantity>0').get(req.params.id).c;
  if (used) return res.status(400).json({ error: 'Kho còn hàng' });
  db.prepare('DELETE FROM warehouses WHERE id=?').run(req.params.id);
  res.json({ message: 'OK' });
});
module.exports = router;
FILE_END

# ============ routes/customer-types.js ============
cat > routes/customer-types.js << 'FILE_END'
const express = require('express');
const db = require('../database');
const { auth, requireRole } = require('../middleware/auth');
const router = express.Router();

router.get('/', auth, (req, res) => res.json(db.prepare('SELECT * FROM customer_types ORDER BY id').all()));
router.post('/', auth, requireRole('admin','manager'), (req, res) => {
  const { name, discount_percent } = req.body;
  if (!name) return res.status(400).json({ error: 'Thiếu tên' });
  const r = db.prepare('INSERT INTO customer_types (name,discount_percent) VALUES (?,?)')
    .run(name, Number(discount_percent) || 0);
  res.json({ id: r.lastInsertRowid });
});
router.put('/:id', auth, requireRole('admin','manager'), (req, res) => {
  const { name, discount_percent } = req.body;
  db.prepare('UPDATE customer_types SET name=?, discount_percent=? WHERE id=?')
    .run(name, Number(discount_percent) || 0, req.params.id);
  res.json({ message: 'OK' });
});
router.delete('/:id', auth, requireRole('admin','manager'), (req, res) => {
  const used = db.prepare('SELECT COUNT(*) c FROM customers WHERE customer_type_id=?').get(req.params.id).c;
  if (used) return res.status(400).json({ error: 'Đang được dùng' });
  db.prepare('DELETE FROM customer_types WHERE id=?').run(req.params.id);
  res.json({ message: 'OK' });
});
module.exports = router;
FILE_END

# ============ routes/products.js ============
cat > routes/products.js << 'FILE_END'
const express = require('express');
const db = require('../database');
const { auth, requireRole } = require('../middleware/auth');
const router = express.Router();

router.get('/public/search', (req, res) => {
  const q = (req.query.q || '').trim();
  let sql = `SELECT p.id, p.barcode, p.name, p.unit, p.sell_price, p.expiry_date,
    p.discount_percent, p.is_hot, c.name category_name
    FROM products p LEFT JOIN categories c ON p.category_id=c.id WHERE p.active=1`;
  if (q) { sql += ` AND (p.name LIKE ? OR p.barcode LIKE ?) LIMIT 50`;
    return res.json(db.prepare(sql).all(`%${q}%`, `%${q}%`)); }
  sql += ' LIMIT 50'; res.json(db.prepare(sql).all());
});

router.get('/public/:barcode', (req, res) => {
  const p = db.prepare(`SELECT p.id, p.barcode, p.name, p.unit, p.sell_price, p.expiry_date,
    p.discount_percent, p.is_hot, c.name category_name
    FROM products p LEFT JOIN categories c ON p.category_id=c.id
    WHERE p.barcode=? AND p.active=1`).get(req.params.barcode);
  if (!p) return res.status(404).json({ error: 'Không tìm thấy' });
  res.json(p);
});

router.get('/', auth, (req, res) => {
  res.json(db.prepare(`SELECT p.*, c.name category_name, s.name supplier_name
    FROM products p LEFT JOIN categories c ON p.category_id=c.id
    LEFT JOIN suppliers s ON p.supplier_id=s.id ORDER BY p.id DESC`).all());
});

router.get('/export.csv', auth, (req, res) => {
  const rows = db.prepare(`SELECT p.barcode,p.name,c.name category,s.name supplier,p.unit,
    p.cost_price,p.sell_price,p.vat,p.expiry_date,p.min_stock,p.max_stock,p.discount_percent,p.is_hot
    FROM products p LEFT JOIN categories c ON p.category_id=c.id
    LEFT JOIN suppliers s ON p.supplier_id=s.id WHERE p.active=1`).all();
  const head = 'barcode,name,category,supplier,unit,cost_price,sell_price,vat,expiry_date,min_stock,max_stock,discount_percent,is_hot';
  const lines = rows.map(r => Object.values(r).map(v => `"${String(v ?? '').replace(/"/g,'""')}"`).join(','));
  res.setHeader('Content-Type', 'text/csv; charset=utf-8');
  res.setHeader('Content-Disposition', 'attachment; filename="products.csv"');
  res.send('\uFEFF' + head + '\n' + lines.join('\n'));
});

router.post('/import', auth, requireRole('admin','manager','warehouse'), (req, res) => {
  const { rows } = req.body;
  if (!Array.isArray(rows)) return res.status(400).json({ error: 'Dữ liệu sai' });
  const ins = db.prepare(`INSERT INTO products (barcode,name,category_id,supplier_id,unit,
    cost_price,sell_price,vat,expiry_date,min_stock,max_stock,discount_percent,is_hot)
    VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)
    ON CONFLICT(barcode) DO UPDATE SET name=excluded.name, sell_price=excluded.sell_price,
    discount_percent=excluded.discount_percent, is_hot=excluded.is_hot`);
  let n = 0;
  const tx = db.transaction(() => {
    rows.forEach(r => {
      if (!r.barcode || !r.name) return;
      const cat = db.prepare('SELECT id FROM categories WHERE name=?').get(r.category || '');
      const sup = db.prepare('SELECT id FROM suppliers WHERE name=?').get(r.supplier || '');
      ins.run(r.barcode, r.name, cat?.id || null, sup?.id || null, r.unit || 'cái',
        Number(r.cost_price) || 0, Number(r.sell_price) || 0, Number(r.vat) || 0,
        r.expiry_date || null, Number(r.min_stock) || 5, Number(r.max_stock) || 1000,
        Number(r.discount_percent) || 0, r.is_hot === '1' || r.is_hot === 1 ? 1 : 0);
      n++;
    });
  });
  tx();
  res.json({ message: 'Import ' + n + ' dòng' });
});

router.get('/:id', auth, (req, res) => {
  const p = db.prepare('SELECT * FROM products WHERE id=?').get(req.params.id);
  if (!p) return res.status(404).json({ error: 'Không tìm thấy' });
  res.json(p);
});

router.get('/barcode/:barcode', auth, (req, res) => {
  const p = db.prepare(`SELECT p.*, (SELECT SUM(quantity) FROM inventory WHERE product_id=p.id) stock
    FROM products p WHERE p.barcode=? AND p.active=1`).get(req.params.barcode);
  if (!p) return res.status(404).json({ error: 'Không tìm thấy' });
  res.json(p);
});

router.post('/', auth, requireRole('admin','manager','warehouse'), (req, res) => {
  const { barcode, name, category_id, supplier_id, unit, cost_price, sell_price,
    vat, expiry_date, min_stock, max_stock, discount_percent, is_hot } = req.body;
  if (!barcode || !name) return res.status(400).json({ error: 'Thiếu mã/tên' });
  try {
    const r = db.prepare(`INSERT INTO products (barcode,name,category_id,supplier_id,unit,
      cost_price,sell_price,vat,expiry_date,min_stock,max_stock,discount_percent,is_hot)
      VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)`)
      .run(barcode, name, category_id||null, supplier_id||null, unit||'cái',
        cost_price||0, sell_price||0, vat||0, expiry_date||null, min_stock||5, max_stock||1000,
        Number(discount_percent) || 0, is_hot ? 1 : 0);
    res.json({ id: r.lastInsertRowid });
  } catch (e) { res.status(400).json({ error: e.message }); }
});

router.put('/:id', auth, requireRole('admin','manager','warehouse'), (req, res) => {
  const { barcode, name, category_id, supplier_id, unit, cost_price, sell_price,
    vat, expiry_date, min_stock, max_stock, active, discount_percent, is_hot } = req.body;
  try {
    db.prepare(`UPDATE products SET barcode=?, name=?, category_id=?, supplier_id=?, unit=?,
      cost_price=?, sell_price=?, vat=?, expiry_date=?, min_stock=?, max_stock=?, active=?,
      discount_percent=?, is_hot=? WHERE id=?`)
      .run(barcode, name, category_id||null, supplier_id||null, unit||'cái',
        cost_price||0, sell_price||0, vat||0, expiry_date||null,
        min_stock||5, max_stock||1000, active===undefined?1:active,
        Number(discount_percent) || 0, is_hot ? 1 : 0, req.params.id);
    res.json({ message: 'OK' });
  } catch (e) { res.status(400).json({ error: e.message }); }
});

router.delete('/:id', auth, requireRole('admin','manager'), (req, res) => {
  db.prepare('UPDATE products SET active=0 WHERE id=?').run(req.params.id);
  res.json({ message: 'OK' });
});

module.exports = router;
FILE_END

# ============ routes/customers.js ============
cat > routes/customers.js << 'FILE_END'
const express = require('express');
const db = require('../database');
const { auth, requireRole } = require('../middleware/auth');
const router = express.Router();

router.get('/types', auth, (req, res) => res.json(db.prepare('SELECT * FROM customer_types').all()));

router.get('/', auth, (req, res) => {
  res.json(db.prepare(`SELECT c.*, ct.name type_name, ct.discount_percent
    FROM customers c LEFT JOIN customer_types ct ON c.customer_type_id=ct.id
    ORDER BY c.id DESC`).all());
});

router.get('/export.csv', auth, (req, res) => {
  const rows = db.prepare(`SELECT c.code,c.fullname,c.phone,c.email,c.address,
    ct.name type, c.loyalty_card, c.loyalty_points, c.total_spent
    FROM customers c LEFT JOIN customer_types ct ON c.customer_type_id=ct.id`).all();
  const head = 'code,fullname,phone,email,address,type,loyalty_card,loyalty_points,total_spent';
  const lines = rows.map(r => Object.values(r).map(v => `"${String(v ?? '').replace(/"/g,'""')}"`).join(','));
  res.setHeader('Content-Type', 'text/csv; charset=utf-8');
  res.setHeader('Content-Disposition', 'attachment; filename="customers.csv"');
  res.send('\uFEFF' + head + '\n' + lines.join('\n'));
});

router.get('/:id', auth, (req, res) => {
  const c = db.prepare('SELECT * FROM customers WHERE id=?').get(req.params.id);
  if (!c) return res.status(404).json({ error: 'Không tìm thấy' });
  res.json(c);
});
router.get('/:id/orders', auth, (req, res) => {
  res.json(db.prepare('SELECT * FROM orders WHERE customer_id=? ORDER BY id DESC').all(req.params.id));
});
router.get('/:id/prices', auth, (req, res) => {
  res.json(db.prepare(`SELECT cp.*, p.name product_name FROM customer_prices cp
    JOIN products p ON cp.product_id=p.id WHERE cp.customer_id=?`).all(req.params.id));
});
router.post('/', auth, requireRole('admin','manager','cashier'), (req, res) => {
  const { fullname, phone, email, address, customer_type_id, loyalty_card } = req.body;
  if (!fullname) return res.status(400).json({ error: 'Thiếu tên' });
  const cnt = db.prepare('SELECT COUNT(*) c FROM customers').get().c;
  const code = 'KH' + String(cnt + 1).padStart(3, '0');
  try {
    const r = db.prepare(`INSERT INTO customers (code,fullname,phone,email,address,customer_type_id,loyalty_card)
      VALUES (?,?,?,?,?,?,?)`).run(code, fullname, phone||null, email||null, address||null,
        customer_type_id||1, loyalty_card||null);
    res.json({ id: r.lastInsertRowid, code });
  } catch (e) { res.status(400).json({ error: e.message }); }
});
router.put('/:id', auth, requireRole('admin','manager','cashier'), (req, res) => {
  const { fullname, phone, email, address, customer_type_id, loyalty_card } = req.body;
  db.prepare(`UPDATE customers SET fullname=?, phone=?, email=?, address=?, customer_type_id=?, loyalty_card=? WHERE id=?`)
    .run(fullname, phone||null, email||null, address||null, customer_type_id||1, loyalty_card||null, req.params.id);
  res.json({ message: 'OK' });
});
router.post('/:id/price', auth, requireRole('admin','manager'), (req, res) => {
  const { product_id, price } = req.body;
  db.prepare(`INSERT INTO customer_prices (customer_id,product_id,price) VALUES (?,?,?)
    ON CONFLICT(customer_id,product_id) DO UPDATE SET price=excluded.price`)
    .run(req.params.id, product_id, price);
  res.json({ message: 'OK' });
});
router.delete('/:id/price/:pid', auth, requireRole('admin','manager'), (req, res) => {
  db.prepare('DELETE FROM customer_prices WHERE customer_id=? AND product_id=?').run(req.params.id, req.params.pid);
  res.json({ message: 'OK' });
});
module.exports = router;
FILE_END

# ============ routes/orders.js ============
cat > routes/orders.js << 'FILE_END'
const express = require('express');
const db = require('../database');
const { auth, requireRole } = require('../middleware/auth');
const router = express.Router();

router.get('/', auth, (req, res) => {
  const { status, type } = req.query;
  let sql = `SELECT o.*, c.fullname customer_name, c.phone customer_phone
    FROM orders o LEFT JOIN customers c ON o.customer_id=c.id WHERE 1=1`;
  const params = [];
  if (status) { sql += ' AND o.status=?'; params.push(status); }
  if (type) { sql += ' AND o.order_type=?'; params.push(type); }
  sql += ' ORDER BY o.id DESC LIMIT 300';
  res.json(db.prepare(sql).all(...params));
});

router.get('/export.csv', auth, (req, res) => {
  const rows = db.prepare(`SELECT o.order_code,o.order_type,o.status,o.subtotal,o.discount,
    o.total,o.payment_method,o.created_at,c.fullname customer,c.phone
    FROM orders o LEFT JOIN customers c ON o.customer_id=c.id ORDER BY o.id DESC`).all();
  const head = 'order_code,type,status,subtotal,discount,total,payment_method,created_at,customer,phone';
  const lines = rows.map(r => Object.values(r).map(v => `"${String(v ?? '').replace(/"/g,'""')}"`).join(','));
  res.setHeader('Content-Type', 'text/csv; charset=utf-8');
  res.setHeader('Content-Disposition', 'attachment; filename="orders.csv"');
  res.send('\uFEFF' + head + '\n' + lines.join('\n'));
});

router.get('/:id', auth, (req, res) => {
  const o = db.prepare(`SELECT o.*, c.fullname customer_name, c.phone customer_phone
    FROM orders o LEFT JOIN customers c ON o.customer_id=c.id WHERE o.id=?`).get(req.params.id);
  if (!o) return res.status(404).json({ error: 'Không tìm thấy' });
  o.items = db.prepare('SELECT * FROM order_items WHERE order_id=?').all(o.id);
  res.json(o);
});

router.put('/:id/status', auth, requireRole('admin','manager','cashier'), (req, res) => {
  const { status } = req.body;
  if (!['pending','processing','completed','cancelled'].includes(status)) {
    return res.status(400).json({ error: 'Trạng thái sai' });
  }
  const o = db.prepare('SELECT * FROM orders WHERE id=?').get(req.params.id);
  if (!o) return res.status(404).json({ error: 'Không tìm thấy' });

  const tx = db.transaction(() => {
    if (status === 'completed' && o.status !== 'completed' && o.order_type === 'online') {
      const items = db.prepare('SELECT * FROM order_items WHERE order_id=?').all(o.id);
      const getInv = db.prepare('SELECT * FROM inventory WHERE product_id=? AND warehouse_id=1').get;
      const upd = db.prepare('UPDATE inventory SET quantity=quantity-? WHERE product_id=? AND warehouse_id=1');
      items.forEach(it => {
        const row = getInv(it.product_id);
        if (row && row.quantity >= it.quantity) {
          upd.run(it.quantity, it.product_id);
          db.prepare(`INSERT INTO stock_movements (product_id,warehouse_id,type,quantity,ref_type,ref_id)
            VALUES (?,1,'export',?,?,?)`).run(it.product_id, it.quantity, 'order', o.id);
        }
      });
      if (o.customer_id) {
        if (o.total >= 100000) {
          const c = db.prepare('SELECT * FROM customers WHERE id=?').get(o.customer_id);
          if (c && !c.loyalty_card) {
            const card = 'LT' + String(c.id).padStart(3, '0');
            db.prepare('UPDATE customers SET loyalty_card=?, customer_type_id=2 WHERE id=?').run(card, c.id);
          }
        }
        const points = Math.floor(o.total / 10000);
        db.prepare('UPDATE customers SET loyalty_points=loyalty_points+?, total_spent=total_spent+? WHERE id=?')
          .run(points, o.total, o.customer_id);
      }
    }
    db.prepare("UPDATE orders SET status=?, updated_at=datetime('now','localtime') WHERE id=?").run(status, o.id);
  });
  tx();
  res.json({ message: 'OK' });
});

module.exports = router;
FILE_END

# ============ routes/inventory.js ============
cat > routes/inventory.js << 'FILE_END'
const express = require('express');
const db = require('../database');
const { auth, requireRole } = require('../middleware/auth');
const router = express.Router();

router.get('/warehouses', auth, (req, res) => res.json(db.prepare('SELECT * FROM warehouses').all()));

router.get('/', auth, (req, res) => {
  res.json(db.prepare(`SELECT i.*, p.name product_name, p.barcode, p.unit,
    w.name warehouse_name, p.min_stock, p.max_stock
    FROM inventory i JOIN products p ON i.product_id=p.id
    JOIN warehouses w ON i.warehouse_id=w.id WHERE p.active=1 ORDER BY p.name`).all());
});

router.get('/alerts', auth, (req, res) => {
  res.json(db.prepare(`SELECT i.*, p.name product_name, p.min_stock, p.max_stock, w.name warehouse_name,
    CASE WHEN i.quantity < p.min_stock THEN 'low'
         WHEN i.quantity > p.max_stock THEN 'high' ELSE 'ok' END alert
    FROM inventory i JOIN products p ON i.product_id=p.id
    JOIN warehouses w ON i.warehouse_id=w.id
    WHERE p.active=1 AND (i.quantity < p.min_stock OR i.quantity > p.max_stock)`).all());
});

router.post('/import', auth, requireRole('admin','manager','warehouse'), (req, res) => {
  const { supplier_id, warehouse_id, items, note } = req.body;
  if (!items || !items.length) return res.status(400).json({ error: 'Danh sách trống' });
  const tx = db.transaction(() => {
    let total = 0;
    const cnt = db.prepare('SELECT COUNT(*) c FROM purchase_orders').get().c;
    const code = 'PN' + String(cnt + 1).padStart(5, '0');
    const ins = db.prepare(`INSERT INTO purchase_orders
      (po_code,supplier_id,user_id,warehouse_id,total,note) VALUES (?,?,?,?,?,?)`)
      .run(code, supplier_id||null, req.user.id, warehouse_id, 0, note||null);
    const poId = ins.lastInsertRowid;
    const insItem = db.prepare('INSERT INTO purchase_order_items (po_id,product_id,quantity,unit_cost) VALUES (?,?,?,?)');
    items.forEach(it => {
      insItem.run(poId, it.product_id, it.quantity, it.unit_cost);
      total += it.quantity * it.unit_cost;
      db.prepare(`INSERT INTO inventory (product_id,warehouse_id,quantity) VALUES (?,?,?)
        ON CONFLICT(product_id,warehouse_id) DO UPDATE SET quantity=quantity+excluded.quantity`)
        .run(it.product_id, warehouse_id, it.quantity);
      db.prepare(`INSERT INTO stock_movements (product_id,warehouse_id,type,quantity,ref_type,ref_id)
        VALUES (?,?,'import',?,?,?)`).run(it.product_id, warehouse_id, it.quantity, 'purchase', poId);
    });
    db.prepare('UPDATE purchase_orders SET total=? WHERE id=?').run(total, poId);
    return { poId, code, total };
  });
  try { res.json(tx()); } catch (e) { res.status(400).json({ error: e.message }); }
});

router.get('/purchase-orders', auth, (req, res) => {
  res.json(db.prepare(`SELECT po.*, s.name supplier_name, w.name warehouse_name
    FROM purchase_orders po LEFT JOIN suppliers s ON po.supplier_id=s.id
    LEFT JOIN warehouses w ON po.warehouse_id=w.id ORDER BY po.id DESC LIMIT 100`).all());
});

module.exports = router;
FILE_END

# ============ routes/reports.js ============
cat > routes/reports.js << 'FILE_END'
const express = require('express');
const db = require('../database');
const { auth, requireRole } = require('../middleware/auth');
const router = express.Router();

function csv(res, filename, header, rows) {
  const lines = rows.map(r => r.map(v => `"${String(v??'').replace(/"/g,'""')}"`).join(','));
  res.setHeader('Content-Type', 'text/csv; charset=utf-8');
  res.setHeader('Content-Disposition', `attachment; filename="${filename}"`);
  res.send('\uFEFF' + header + '\n' + lines.join('\n'));
}

router.get('/summary', auth, requireRole('admin','manager','accountant'), (req, res) => {
  const today = db.prepare(`SELECT COUNT(*) orders, COALESCE(SUM(total),0) revenue
    FROM orders WHERE status='completed' AND date(created_at)=date('now','localtime')`).get();
  const month = db.prepare(`SELECT COUNT(*) orders, COALESCE(SUM(total),0) revenue
    FROM orders WHERE status='completed' AND strftime('%Y-%m',created_at)=strftime('%Y-%m','now','localtime')`).get();
  const customers = db.prepare('SELECT COUNT(*) c FROM customers').get().c;
  const products = db.prepare('SELECT COUNT(*) c FROM products WHERE active=1').get().c;
  const lowStock = db.prepare(`SELECT COUNT(*) c FROM inventory i JOIN products p ON i.product_id=p.id
    WHERE p.active=1 AND i.quantity < p.min_stock`).get().c;
  res.json({ today, month, customers, products, lowStock });
});

router.get('/revenue', auth, requireRole('admin','manager','accountant'), (req, res) => {
  const { from, to } = req.query;
  let sql = `SELECT date(created_at) day, COUNT(*) orders, SUM(total) revenue
    FROM orders WHERE status='completed'`;
  const p = [];
  if (from) { sql += ' AND date(created_at)>=?'; p.push(from); }
  if (to) { sql += ' AND date(created_at)<=?'; p.push(to); }
  sql += ' GROUP BY date(created_at) ORDER BY day DESC';
  res.json(db.prepare(sql).all(...p));
});

router.get('/revenue/export.csv', auth, requireRole('admin','manager','accountant'), (req, res) => {
  const rows = db.prepare(`SELECT date(created_at) day, COUNT(*) orders, SUM(total) revenue
    FROM orders WHERE status='completed' GROUP BY date(created_at) ORDER BY day DESC`).all();
  csv(res, 'revenue.csv', 'day,orders,revenue', rows.map(r => [r.day, r.orders, r.revenue]));
});

router.get('/top-products', auth, requireRole('admin','manager','accountant'), (req, res) => {
  res.json(db.prepare(`SELECT oi.product_name, SUM(oi.quantity) qty, SUM(oi.total_price) revenue
    FROM order_items oi JOIN orders o ON oi.order_id=o.id WHERE o.status='completed'
    GROUP BY oi.product_id ORDER BY revenue DESC LIMIT 20`).all());
});

router.get('/top-products/export.csv', auth, requireRole('admin','manager','accountant'), (req, res) => {
  const rows = db.prepare(`SELECT oi.product_name, SUM(oi.quantity) qty, SUM(oi.total_price) revenue
    FROM order_items oi JOIN orders o ON oi.order_id=o.id WHERE o.status='completed'
    GROUP BY oi.product_id ORDER BY revenue DESC LIMIT 100`).all();
  csv(res, 'top.csv', 'product,qty,revenue', rows.map(r => [r.product_name, r.qty, r.revenue]));
});

router.get('/by-supplier', auth, requireRole('admin','manager','accountant'), (req, res) => {
  res.json(db.prepare(`SELECT s.name supplier_name, SUM(oi.quantity) qty, SUM(oi.total_price) revenue
    FROM order_items oi JOIN orders o ON oi.order_id=o.id JOIN products p ON oi.product_id=p.id
    LEFT JOIN suppliers s ON p.supplier_id=s.id WHERE o.status='completed'
    GROUP BY p.supplier_id ORDER BY revenue DESC`).all());
});

router.get('/by-supplier/export.csv', auth, requireRole('admin','manager','accountant'), (req, res) => {
  const rows = db.prepare(`SELECT s.name supplier_name, SUM(oi.quantity) qty, SUM(oi.total_price) revenue
    FROM order_items oi JOIN orders o ON oi.order_id=o.id JOIN products p ON oi.product_id=p.id
    LEFT JOIN suppliers s ON p.supplier_id=s.id WHERE o.status='completed'
    GROUP BY p.supplier_id ORDER BY revenue DESC`).all();
  csv(res, 'bysup.csv', 'supplier,qty,revenue', rows.map(r => [r.supplier_name || '(Không rõ)', r.qty, r.revenue]));
});

module.exports = router;
FILE_END

# ============ routes/backup.js ============
cat > routes/backup.js << 'FILE_END'
const express = require('express');
const path = require('path');
const fs = require('fs');
const { auth, requireRole } = require('../middleware/auth');
const router = express.Router();
const DIR = path.join(__dirname, '..', 'backups');
if (!fs.existsSync(DIR)) fs.mkdirSync(DIR, { recursive: true });

router.post('/', auth, requireRole('admin','manager'), (req, res) => {
  try {
    const ts = new Date().toISOString().replace(/[:.]/g, '-').slice(0, 19);
    const n = `emarket-${ts}.db`;
    fs.copyFileSync(path.join(__dirname, '..', 'emarket.db'), path.join(DIR, n));
    res.json({ message: 'OK', file: n });
  } catch (e) { res.status(500).json({ error: e.message }); }
});

router.get('/list', auth, requireRole('admin','manager'), (req, res) => {
  const files = fs.readdirSync(DIR).filter(f => f.endsWith('.db')).map(f => {
    const st = fs.statSync(path.join(DIR, f));
    return { name: f, size: st.size, created_at: st.mtime.toISOString() };
  });
  res.json(files.sort((a, b) => b.created_at.localeCompare(a.created_at)));
});

router.get('/download/:name', auth, requireRole('admin'), (req, res) => {
  const f = path.join(DIR, path.basename(req.params.name));
  if (!fs.existsSync(f)) return res.status(404).json({ error: 'Không có' });
  res.download(f);
});
module.exports = router;
FILE_END

# ============ routes/promotions.js ============
cat > routes/promotions.js << 'FILE_END'
const express = require('express');
const db = require('../database');
const { auth, requireRole } = require('../middleware/auth');
const router = express.Router();

function validatePromo(code, subtotal, phone) {
  if (!code || !code.trim()) return { error: 'Vui lòng nhập mã' };
  const p = db.prepare('SELECT * FROM promotions WHERE code=? AND active=1').get(code.trim().toUpperCase());
  if (!p) return { error: 'Mã không tồn tại hoặc đã khóa' };
  const today = new Date().toISOString().slice(0, 10);
  if (p.start_date && p.start_date > today) return { error: 'Mã chưa tới ngày' };
  if (p.end_date && p.end_date < today) return { error: 'Mã hết hạn' };
  if (p.usage_limit && p.used_count >= p.usage_limit) return { error: 'Mã hết lượt' };
  if (subtotal < p.min_order_value) return { error: `Đơn tối thiểu ${Number(p.min_order_value).toLocaleString('vi-VN')}đ` };
  if (phone) {
    const c = db.prepare('SELECT id FROM customers WHERE phone=?').get(phone);
    if (c) {
      const used = db.prepare('SELECT id FROM promo_usages WHERE promo_id=? AND customer_id=?').get(p.id, c.id);
      if (used) return { error: 'Bạn đã dùng mã này' };
    }
  }
  let d = 0;
  if (p.discount_type === 'percent') {
    d = subtotal * p.discount_value / 100;
    if (p.max_discount && d > p.max_discount) d = p.max_discount;
  } else d = Math.min(p.discount_value, subtotal);
  return {
    promo_id: p.id, code: p.code, description: p.description,
    discount: Math.round(d), discount_type: p.discount_type, discount_value: p.discount_value
  };
}

router.get('/', auth, requireRole('admin','manager'), (req, res) => {
  res.json(db.prepare('SELECT * FROM promotions ORDER BY id DESC').all());
});
router.post('/', auth, requireRole('admin','manager'), (req, res) => {
  const { code, description, discount_type, discount_value, min_order_value,
    max_discount, usage_limit, start_date, end_date } = req.body;
  if (!code || !discount_type || discount_value === undefined) return res.status(400).json({ error: 'Thiếu TT' });
  try {
    const r = db.prepare(`INSERT INTO promotions (code,description,discount_type,discount_value,
      min_order_value,max_discount,usage_limit,start_date,end_date) VALUES (?,?,?,?,?,?,?,?,?)`)
      .run(code.trim().toUpperCase(), description || null, discount_type,
        Number(discount_value), Number(min_order_value) || 0,
        max_discount ? Number(max_discount) : null,
        usage_limit ? Number(usage_limit) : null,
        start_date || null, end_date || null);
    res.json({ id: r.lastInsertRowid });
  } catch (e) { res.status(400).json({ error: e.message }); }
});
router.put('/:id', auth, requireRole('admin','manager'), (req, res) => {
  const { code, description, discount_type, discount_value, min_order_value,
    max_discount, usage_limit, start_date, end_date, active } = req.body;
  try {
    db.prepare(`UPDATE promotions SET code=?, description=?, discount_type=?, discount_value=?,
      min_order_value=?, max_discount=?, usage_limit=?, start_date=?, end_date=?, active=? WHERE id=?`)
      .run(code.trim().toUpperCase(), description || null, discount_type,
        Number(discount_value), Number(min_order_value) || 0,
        max_discount ? Number(max_discount) : null,
        usage_limit ? Number(usage_limit) : null,
        start_date || null, end_date || null, active ? 1 : 0, req.params.id);
    res.json({ message: 'OK' });
  } catch (e) { res.status(400).json({ error: e.message }); }
});
router.delete('/:id', auth, requireRole('admin','manager'), (req, res) => {
  db.prepare('DELETE FROM promo_usages WHERE promo_id=?').run(req.params.id);
  db.prepare('DELETE FROM promotions WHERE id=?').run(req.params.id);
  res.json({ message: 'OK' });
});

router.validatePromo = validatePromo;
module.exports = router;
FILE_END

# ============ routes/shop.js ============
cat > routes/shop.js << 'FILE_END'
const express = require('express');
const db = require('../database');
const { auth, optionalAuth } = require('../middleware/auth');
const { validatePromo } = require('./promotions');
const router = express.Router();

router.get('/categories', (req, res) => {
  res.json(db.prepare(`SELECT c.*, (SELECT COUNT(*) FROM products WHERE category_id=c.id AND active=1) count
    FROM categories c ORDER BY c.id`).all());
});

router.get('/products', (req, res) => {
  const { q, category_id, sort } = req.query;
  let sql = `SELECT p.id, p.barcode, p.name, p.unit, p.sell_price, p.expiry_date,
    p.discount_percent, p.is_hot, c.id category_id, c.name category_name,
    COALESCE((SELECT SUM(oi.quantity) FROM order_items oi JOIN orders o ON oi.order_id=o.id
      WHERE oi.product_id=p.id AND o.status='completed'), 0) sold
    FROM products p LEFT JOIN categories c ON p.category_id=c.id WHERE p.active=1`;
  const params = [];
  if (q) { sql += ' AND (p.name LIKE ? OR p.barcode LIKE ?)'; params.push(`%${q}%`, `%${q}%`); }
  if (category_id) { sql += ' AND p.category_id=?'; params.push(category_id); }
  if (sort === 'price_asc') sql += ' ORDER BY p.sell_price ASC';
  else if (sort === 'price_desc') sql += ' ORDER BY p.sell_price DESC';
  else if (sort === 'sold') sql += ' ORDER BY sold DESC';
  else sql += ' ORDER BY p.is_hot DESC, p.id DESC';
  sql += ' LIMIT 200';
  res.json(db.prepare(sql).all(...params));
});

router.get('/products/:id', (req, res) => {
  const p = db.prepare(`SELECT p.*, c.name category_name, s.name supplier_name,
    COALESCE((SELECT SUM(oi.quantity) FROM order_items oi JOIN orders o ON oi.order_id=o.id
      WHERE oi.product_id=p.id AND o.status='completed'), 0) sold
    FROM products p LEFT JOIN categories c ON p.category_id=c.id
    LEFT JOIN suppliers s ON p.supplier_id=s.id
    WHERE p.id=? AND p.active=1`).get(req.params.id);
  if (!p) return res.status(404).json({ error: 'Không tồn tại' });
  p.related = db.prepare(`SELECT id, name, sell_price, unit, discount_percent, is_hot
    FROM products WHERE category_id=? AND id<>? AND active=1 LIMIT 6`).all(p.category_id, p.id);
  res.json(p);
});

router.post('/check-promo', (req, res) => {
  const { code, subtotal, phone } = req.body;
  const r = validatePromo(code, Number(subtotal) || 0, phone || null);
  if (r.error) return res.status(400).json({ error: r.error });
  res.json(r);
});

function genCode() {
  const c = db.prepare('SELECT COUNT(*) c FROM orders').get().c;
  return 'DH' + String(c + 1).padStart(6, '0');
}

router.post('/orders', optionalAuth, (req, res) => {
  const { customer_name, customer_phone, customer_address, items, note, promo_code } = req.body;
  if (!items || !items.length) return res.status(400).json({ error: 'Giỏ trống' });
  if (!customer_name || !customer_name.trim()) return res.status(400).json({ error: 'Thiếu tên' });
  const phone = (customer_phone || '').replace(/\s/g, '');
  if (!/^0\d{9,10}$/.test(phone)) return res.status(400).json({ error: 'SĐT sai' });

  const tx = db.transaction(() => {
    let customer_id, customer;
    if (req.user && req.user.type === 'customer') {
      customer = db.prepare('SELECT * FROM customers WHERE id=?').get(req.user.id);
      if (customer) {
        customer_id = customer.id;
        if (customer_address && customer_address !== customer.address) {
          db.prepare('UPDATE customers SET address=? WHERE id=?').run(customer_address, customer.id);
        }
      }
    }
    if (!customer_id) {
      customer = db.prepare('SELECT * FROM customers WHERE phone=?').get(phone);
      if (customer) {
        customer_id = customer.id;
        if (customer_address && !customer.address) {
          db.prepare('UPDATE customers SET address=? WHERE id=?').run(customer_address, customer.id);
        }
      } else {
        const cnt = db.prepare('SELECT COUNT(*) c FROM customers').get().c;
        const r = db.prepare(`INSERT INTO customers (code,fullname,phone,address,customer_type_id)
          VALUES (?,?,?,?,1)`).run('KH'+String(cnt+1).padStart(3,'0'), customer_name.trim(), phone, customer_address||null);
        customer_id = r.lastInsertRowid;
      }
    }

    let subtotal = 0;
    const lines = items.map(it => {
      const p = db.prepare('SELECT * FROM products WHERE id=? AND active=1').get(it.product_id);
      if (!p) throw new Error('SP không tồn tại');
      let price = p.sell_price;
      if (p.discount_percent > 0) price = Math.round(price * (100 - p.discount_percent) / 100);
      const cp = db.prepare('SELECT price FROM customer_prices WHERE customer_id=? AND product_id=?')
        .get(customer_id, p.id);
      if (cp) price = cp.price;
      const total = price * it.quantity;
      subtotal += total;
      return { product_id: p.id, product_name: p.name, quantity: it.quantity, unit_price: price, total_price: total };
    });

    let discount = 0;
    const ct = db.prepare(`SELECT ct.discount_percent FROM customers c
      JOIN customer_types ct ON c.customer_type_id=ct.id WHERE c.id=?`).get(customer_id);
    if (ct && ct.discount_percent) discount = subtotal * ct.discount_percent / 100;

    let promo_discount = 0, appliedPromo = null;
    if (promo_code) {
      const v = validatePromo(promo_code, subtotal, phone);
      if (v.error) throw new Error(v.error);
      promo_discount = v.discount;
      appliedPromo = v;
    }
    const finalTotal = Math.max(0, subtotal - discount - promo_discount);

    const code = genCode();
    const ins = db.prepare(`INSERT INTO orders (order_code,customer_id,order_type,status,
      subtotal,discount,total,payment_method,note,promo_code,promo_discount)
      VALUES (?,?,'online','pending',?,?,?,'COD',?,?,?)`)
      .run(code, customer_id, subtotal, discount + promo_discount, finalTotal,
        note || null, appliedPromo ? appliedPromo.code : null, promo_discount);
    const orderId = ins.lastInsertRowid;

    const insItem = db.prepare(`INSERT INTO order_items
      (order_id,product_id,product_name,quantity,unit_price,total_price) VALUES (?,?,?,?,?,?)`);
    lines.forEach(l => insItem.run(orderId, l.product_id, l.product_name, l.quantity, l.unit_price, l.total_price));

    if (appliedPromo) {
      db.prepare('UPDATE promotions SET used_count=used_count+1 WHERE id=?').run(appliedPromo.promo_id);
      db.prepare('INSERT INTO promo_usages (promo_id,customer_id,order_id) VALUES (?,?,?)')
        .run(appliedPromo.promo_id, customer_id, orderId);
    }
    return { orderId, code, subtotal, discount, promo_discount,
      total: finalTotal, promo_code: appliedPromo ? appliedPromo.code : null };
  });

  try { res.json(tx()); } catch (e) { res.status(400).json({ error: e.message }); }
});

router.get('/track', (req, res) => {
  const phone = (req.query.phone || '').replace(/\s/g, '');
  if (!phone) return res.status(400).json({ error: 'Nhập SĐT' });
  const customer = db.prepare('SELECT * FROM customers WHERE phone=?').get(phone);
  if (!customer) return res.json({ customer: null, orders: [] });
  const orders = db.prepare(`SELECT id, order_code, status, subtotal, discount, total,
    payment_method, note, created_at, updated_at, promo_code, promo_discount
    FROM orders WHERE customer_id=? AND order_type='online' ORDER BY id DESC LIMIT 50`).all(customer.id);
  orders.forEach(o => {
    o.items = db.prepare('SELECT product_name, quantity, unit_price, total_price FROM order_items WHERE order_id=?').all(o.id);
  });
  res.json({ customer: { fullname: customer.fullname, phone: customer.phone }, orders });
});

router.get('/my-orders', auth, (req, res) => {
  if (req.user.type !== 'customer') return res.status(403).json({ error: 'Chỉ khách' });
  const orders = db.prepare(`SELECT id, order_code, status, subtotal, discount, total,
    promo_code, promo_discount, payment_method, note, created_at, updated_at
    FROM orders WHERE customer_id=? AND order_type='online' ORDER BY id DESC LIMIT 100`).all(req.user.id);
  orders.forEach(o => {
    o.items = db.prepare('SELECT product_name, quantity, unit_price, total_price FROM order_items WHERE order_id=?').all(o.id);
  });
  res.json(orders);
});

router.get('/my-profile', auth, (req, res) => {
  if (req.user.type !== 'customer') return res.status(403).json({ error: 'Chỉ khách' });
  const c = db.prepare(`SELECT id,code,fullname,phone,email,address,loyalty_card,
    loyalty_points,total_spent,created_at FROM customers WHERE id=?`).get(req.user.id);
  if (!c) return res.status(404).json({ error: 'Không có' });
  res.json(c);
});

router.put('/update-profile', auth, (req, res) => {
  if (req.user.type !== 'customer') return res.status(403).json({ error: 'Chỉ khách' });
  const { fullname, email, address } = req.body;
  if (!fullname || !fullname.trim()) return res.status(400).json({ error: 'Thiếu tên' });
  db.prepare('UPDATE customers SET fullname=?, email=?, address=? WHERE id=?')
    .run(fullname.trim(), email || null, address || null, req.user.id);
  res.json({ message: 'OK' });
});

module.exports = router;
FILE_END

# ============ server.js ============
cat > server.js << 'FILE_END'
const express = require('express');
const cors = require('cors');
const path = require('path');
const fs = require('fs');

const app = express();
app.use(cors());
app.use(express.json({ limit: '10mb' }));
app.use(express.static(path.join(__dirname, 'public')));

app.use('/api/auth', require('./routes/auth'));
app.use('/api/users', require('./routes/users'));
app.use('/api/categories', require('./routes/categories'));
app.use('/api/suppliers', require('./routes/suppliers'));
app.use('/api/warehouses', require('./routes/warehouses'));
app.use('/api/customer-types', require('./routes/customer-types'));
app.use('/api/products', require('./routes/products'));
app.use('/api/customers', require('./routes/customers'));
app.use('/api/orders', require('./routes/orders'));
app.use('/api/inventory', require('./routes/inventory'));
app.use('/api/reports', require('./routes/reports'));
app.use('/api/backup', require('./routes/backup'));
app.use('/api/promotions', require('./routes/promotions'));
app.use('/api/shop', require('./routes/shop'));

app.get('/api/health', (req, res) => res.json({ status: 'ok' }));
app.get('/', (req, res) => res.redirect('/dashboard.html'));

app.use((err, req, res, next) => { console.error(err); res.status(500).json({ error: err.message }); });

function dailyBackup() {
  try {
    const dir = path.join(__dirname, 'backups');
    if (!fs.existsSync(dir)) fs.mkdirSync(dir, { recursive: true });
    const ts = new Date().toISOString().replace(/[:.]/g, '-').slice(0, 19);
    fs.copyFileSync(path.join(__dirname, 'emarket.db'), path.join(dir, `emarket-${ts}.db`));
  } catch (e) { console.error('Backup:', e.message); }
}
setTimeout(dailyBackup, 5000);
setInterval(dailyBackup, 86400000);

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
  console.log(`🛒 eMarket: http://localhost:${PORT}`);
  console.log(`   Shop:    http://localhost:${PORT}/shop.html`);
  console.log(`   Login:   http://localhost:${PORT}/login.html`);
});
FILE_END

# ============ public/css/style.css ============
cat > public/css/style.css << 'FILE_END'
* { box-sizing: border-box; margin: 0; padding: 0; }
body { font-family: 'Segoe UI', Tahoma, sans-serif; background: #f0f2f5; color: #333; font-size: 15px; }
a { color: #1890ff; text-decoration: none; }
a:hover { text-decoration: underline; }
.topbar { background: #1e3a8a; color: #fff; padding: 12px 24px; display: flex; justify-content: space-between; align-items: center; box-shadow: 0 2px 6px rgba(0,0,0,.15); }
.topbar .logo { font-size: 20px; font-weight: bold; }
.topbar .user { display: flex; gap: 12px; align-items: center; }
.topbar .user button { background: #ef4444; color: #fff; border: none; padding: 6px 14px; border-radius: 6px; cursor: pointer; }
.nav { background: #fff; padding: 0 24px; display: flex; gap: 4px; border-bottom: 1px solid #e5e7eb; overflow-x: auto; }
.nav a { padding: 14px 16px; color: #555; white-space: nowrap; border-bottom: 3px solid transparent; }
.nav a.active, .nav a:hover { color: #1e3a8a; border-bottom-color: #1e3a8a; text-decoration: none; }
.container { padding: 24px; max-width: 1400px; margin: 0 auto; }
h1 { font-size: 24px; margin-bottom: 16px; color: #1e3a8a; }
h2 { font-size: 19px; margin-bottom: 12px; }
.card { background: #fff; border-radius: 10px; padding: 20px; box-shadow: 0 1px 3px rgba(0,0,0,.08); margin-bottom: 16px; }
table { width: 100%; border-collapse: collapse; background: #fff; }
th, td { padding: 10px 12px; border-bottom: 1px solid #e5e7eb; text-align: left; }
th { background: #f9fafb; font-weight: 600; color: #555; font-size: 13px; text-transform: uppercase; }
tr:hover td { background: #f9fafb; }
td.num, th.num { text-align: right; }
.btn { display: inline-block; padding: 8px 16px; border: none; border-radius: 6px; cursor: pointer; font-size: 14px; background: #1e3a8a; color: #fff; }
.btn:hover { opacity: .9; }
.btn-sm { padding: 5px 10px; font-size: 13px; }
.btn-success { background: #16a34a; }
.btn-danger { background: #dc2626; }
.btn-warning { background: #f59e0b; }
.btn-secondary { background: #6b7280; }
input, select, textarea { width: 100%; padding: 9px 12px; border: 1px solid #d1d5db; border-radius: 6px; font-size: 14px; font-family: inherit; }
input:focus, select:focus, textarea:focus { outline: none; border-color: #1e3a8a; }
label { display: block; font-size: 13px; font-weight: 600; margin-bottom: 4px; color: #555; }
.form-row { display: grid; grid-template-columns: repeat(auto-fit, minmax(200px, 1fr)); gap: 12px; margin-bottom: 12px; }
.badge { display: inline-block; padding: 3px 9px; border-radius: 12px; font-size: 12px; font-weight: 600; }
.badge-pending { background: #fef3c7; color: #92400e; }
.badge-processing { background: #dbeafe; color: #1e40af; }
.badge-completed { background: #dcfce7; color: #166534; }
.badge-cancelled { background: #fee2e2; color: #991b1b; }
.badge-low { background: #fee2e2; color: #991b1b; }
.badge-high { background: #fef3c7; color: #92400e; }
.badge-ok { background: #dcfce7; color: #166534; }
.stats { display: grid; grid-template-columns: repeat(auto-fit, minmax(200px, 1fr)); gap: 16px; margin-bottom: 20px; }
.stat { background: #fff; padding: 18px; border-radius: 10px; box-shadow: 0 1px 3px rgba(0,0,0,.08); }
.stat .label { font-size: 13px; color: #6b7280; margin-bottom: 6px; }
.stat .value { font-size: 26px; font-weight: bold; color: #1e3a8a; }
.login-wrap { min-height: 100vh; display: flex; align-items: center; justify-content: center; background: linear-gradient(135deg, #1e3a8a, #3b82f6); }
.login-box { background: #fff; padding: 40px; border-radius: 14px; width: 400px; box-shadow: 0 10px 40px rgba(0,0,0,.2); }
.login-box h2 { text-align: center; margin-bottom: 24px; color: #1e3a8a; }
.login-box .btn { width: 100%; margin-top: 16px; padding: 12px; font-size: 16px; }
.modal-backdrop { position: fixed; inset: 0; background: rgba(0,0,0,.5); display: none; align-items: center; justify-content: center; z-index: 100; }
.modal-backdrop.show { display: flex; }
.modal { background: #fff; border-radius: 10px; padding: 24px; width: 700px; max-width: 95%; max-height: 90vh; overflow-y: auto; }
.modal h3 { margin-bottom: 16px; color: #1e3a8a; }
.toast { position: fixed; top: 20px; right: 20px; background: #16a34a; color: #fff; padding: 12px 20px; border-radius: 8px; z-index: 999; display: none; }
.toast.error { background: #dc2626; }
@media print { .topbar, .nav, .no-print, .btn { display: none !important; } body { background: #fff; } .card { box-shadow: none !important; } }
FILE_END

# ============ public/js/common.js ============
cat > public/js/common.js << 'FILE_END'
const API = '/api';
const token = () => localStorage.getItem('token');
const currentUser = () => JSON.parse(localStorage.getItem('user') || 'null');
const getAuthHeaders = () => ({ 'Content-Type': 'application/json', 'Authorization': 'Bearer ' + token() });

async function api(path, method = 'GET', body = null) {
  const opts = { method, headers: getAuthHeaders() };
  if (body) opts.body = JSON.stringify(body);
  const res = await fetch(API + path, opts);
  if (res.status === 401) { logout(); return null; }
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(data.error || 'Lỗi máy chủ');
  return data;
}

async function apiPublic(path) {
  const res = await fetch(API + path);
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(data.error || 'Lỗi');
  return data;
}

function logout() {
  localStorage.removeItem('token');
  localStorage.removeItem('user');
  location.href = '/login.html';
}
function requireAuth() {
  if (!token()) { location.href = '/login.html'; return false; }
  return true;
}
function showToast(msg, isError = false) {
  const t = document.getElementById('toast');
  if (!t) return alert(msg);
  t.textContent = msg;
  t.className = 'toast' + (isError ? ' error' : '');
  t.style.display = 'block';
  setTimeout(() => t.style.display = 'none', 2500);
}
const formatMoney = n => Number(n || 0).toLocaleString('vi-VN') + 'đ';
function formatDate(s) {
  if (!s) return '';
  const d = new Date(s.replace(' ', 'T'));
  if (isNaN(d)) return s;
  return d.toLocaleDateString('vi-VN') + ' ' + d.toLocaleTimeString('vi-VN', {hour:'2-digit',minute:'2-digit'});
}
function statusBadge(s) {
  const map = { pending:['Chờ xử lý','badge-pending'], processing:['Đang xử lý','badge-processing'],
    completed:['Hoàn tất','badge-completed'], cancelled:['Đã hủy','badge-cancelled'] };
  const [t, c] = map[s] || [s, ''];
  return `<span class="badge ${c}">${t}</span>`;
}
function renderNav(active) {
  const u = currentUser();
  if (!u) return '';
  const items = [
    { key:'dashboard', label:'🏠 Tổng quan', href:'/dashboard.html', roles:['admin','manager','cashier','warehouse','accountant'] },
    { key:'orders', label:'📦 Đơn hàng', href:'/orders.html', roles:['admin','manager','cashier','accountant'] },
    { key:'products', label:'🏷️ Hàng hóa', href:'/products.html', roles:['admin','manager','warehouse','cashier'] },
    { key:'customers', label:'👥 Khách hàng', href:'/customers.html', roles:['admin','manager','cashier'] },
    { key:'inventory', label:'📥 Nhập hàng', href:'/inventory.html', roles:['admin','manager','warehouse'] },
    { key:'catalog', label:'📁 Danh mục', href:'/catalog.html', roles:['admin','manager','warehouse'] },
    { key:'promotions', label:'🎟️ Mã KM', href:'/promotions.html', roles:['admin','manager'] },
    { key:'reports', label:'📊 Báo cáo', href:'/reports.html', roles:['admin','manager','accountant'] },
    { key:'users', label:'🔑 Người dùng', href:'/users.html', roles:['admin'] }
  ];
  return `
    <div class="topbar">
      <div class="logo">🛒 eMarket</div>
      <div class="user">
        <span>${u.fullname} (${u.role})</span>
        <button onclick="logout()">Đăng xuất</button>
      </div>
    </div>
    <nav class="nav">
      ${items.filter(i => i.roles.includes(u.role))
        .map(i => `<a href="${i.href}" class="${i.key === active ? 'active' : ''}">${i.label}</a>`).join('')}
    </nav>
    <div class="toast" id="toast"></div>
  `;
}
function downloadCSV(filename, rows, columns) {
  const header = columns.map(c => c.label).join(',');
  const lines = rows.map(r => columns.map(c => {
    const v = typeof c.value === 'function' ? c.value(r) : r[c.value];
    return `"${String(v ?? '').replace(/"/g,'""')}"`;
  }).join(','));
  const blob = new Blob(['\uFEFF' + header + '\n' + lines.join('\n')], { type: 'text/csv;charset=utf-8' });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a'); a.href = url; a.download = filename; a.click();
  URL.revokeObjectURL(url);
}
function parseCSV(text) {
  const lines = text.split(/\r?\n/).filter(l => l.trim());
  if (!lines.length) return [];
  const header = parseCSVLine(lines[0]);
  return lines.slice(1).map(line => {
    const vals = parseCSVLine(line), obj = {};
    header.forEach((h, i) => obj[h.trim()] = (vals[i] || '').trim());
    return obj;
  });
}
function parseCSVLine(line) {
  const out = []; let cur = '', inQ = false;
  for (let i = 0; i < line.length; i++) {
    const c = line[i];
    if (c === '"') { if (inQ && line[i+1] === '"') { cur += '"'; i++; } else inQ = !inQ; }
    else if (c === ',' && !inQ) { out.push(cur); cur = ''; }
    else cur += c;
  }
  out.push(cur); return out;
}
FILE_END

echo ""
echo "✅ Đã tạo tất cả backend + routes!"
echo ""
echo "⚠️  Còn thiếu: public/*.html và public/js/*.js"
echo "   Chạy tiếp: bash setup2.sh (paste phần 2)"
echo ""