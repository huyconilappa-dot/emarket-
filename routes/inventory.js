const express = require('express');
const db = require('../database');
const { auth, requireRole } = require('../middleware/auth');
const router = express.Router();

router.get('/warehouses', auth, (req, res) => res.json(db.prepare('SELECT * FROM warehouses').all()));

router.get('/', auth, (req, res) => {
  res.json(db.prepare(`SELECT i.*, p.name product_name, p.barcode, p.unit,
    w.name warehouse_name, p.min_stock, p.max_stock
    FROM inventory i JOIN products p ON i.product_id=p.id
    JOIN warehouses w ON i.warehouse_id=w.id WHERE p.active=1 ORDER BY p.name`).all());
});

router.get('/alerts', auth, (req, res) => {
  res.json(db.prepare(`SELECT i.*, p.name product_name, p.min_stock, p.max_stock, w.name warehouse_name,
    CASE WHEN i.quantity < p.min_stock THEN 'low'
         WHEN i.quantity > p.max_stock THEN 'high' ELSE 'ok' END alert
    FROM inventory i JOIN products p ON i.product_id=p.id
    JOIN warehouses w ON i.warehouse_id=w.id
    WHERE p.active=1 AND (i.quantity < p.min_stock OR i.quantity > p.max_stock)`).all());
});

router.post('/import', auth, requireRole('admin','manager','warehouse'), (req, res) => {
  const { supplier_id, warehouse_id, items, note } = req.body;
  if (!items || !items.length) return res.status(400).json({ error: 'Danh sách trống' });
  const tx = db.transaction(() => {
    let total = 0;
    const cnt = db.prepare('SELECT COUNT(*) c FROM purchase_orders').get().c;
    const code = 'PN' + String(cnt + 1).padStart(5, '0');
    const ins = db.prepare(`INSERT INTO purchase_orders
      (po_code,supplier_id,user_id,warehouse_id,total,note) VALUES (?,?,?,?,?,?)`)
      .run(code, supplier_id||null, req.user.id, warehouse_id, 0, note||null);
    const poId = ins.lastInsertRowid;
    const insItem = db.prepare('INSERT INTO purchase_order_items (po_id,product_id,quantity,unit_cost) VALUES (?,?,?,?)');
    items.forEach(it => {
      insItem.run(poId, it.product_id, it.quantity, it.unit_cost);
      total += it.quantity * it.unit_cost;
      db.prepare(`INSERT INTO inventory (product_id,warehouse_id,quantity) VALUES (?,?,?)
        ON CONFLICT(product_id,warehouse_id) DO UPDATE SET quantity=quantity+excluded.quantity`)
        .run(it.product_id, warehouse_id, it.quantity);
      db.prepare(`INSERT INTO stock_movements (product_id,warehouse_id,type,quantity,ref_type,ref_id)
        VALUES (?,?,'import',?,?,?)`).run(it.product_id, warehouse_id, it.quantity, 'purchase', poId);
    });
    db.prepare('UPDATE purchase_orders SET total=? WHERE id=?').run(total, poId);
    return { poId, code, total };
  });
  try { res.json(tx()); } catch (e) { res.status(400).json({ error: e.message }); }
});

router.get('/purchase-orders', auth, (req, res) => {
  res.json(db.prepare(`SELECT po.*, s.name supplier_name, w.name warehouse_name
    FROM purchase_orders po LEFT JOIN suppliers s ON po.supplier_id=s.id
    LEFT JOIN warehouses w ON po.warehouse_id=w.id ORDER BY po.id DESC LIMIT 100`).all());
});

module.exports = router;
