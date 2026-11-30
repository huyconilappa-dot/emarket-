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
