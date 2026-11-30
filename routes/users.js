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
