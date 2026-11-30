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
