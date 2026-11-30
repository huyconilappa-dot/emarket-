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
