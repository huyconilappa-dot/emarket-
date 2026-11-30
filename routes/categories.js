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
