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
