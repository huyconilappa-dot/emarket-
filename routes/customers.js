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
