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
