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
