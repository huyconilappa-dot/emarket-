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
