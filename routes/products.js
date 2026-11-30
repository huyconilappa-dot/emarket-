const express = require("express");
const db = require("../database");
const { auth, requireRole } = require("../middleware/auth");
const router = express.Router();

router.get("/public/search", (req, res) => {
  const q = (req.query.q || "").trim();
  let sql = `SELECT p.id, p.barcode, p.name, p.unit, p.sell_price, p.expiry_date,
    p.discount_percent, p.is_hot, c.name category_name
    FROM products p LEFT JOIN categories c ON p.category_id=c.id WHERE p.active=1`;
  if (q) {
    sql += ` AND (p.name LIKE ? OR p.barcode LIKE ?) LIMIT 50`;
    return res.json(db.prepare(sql).all(`%${q}%`, `%${q}%`));
  }
  sql += " LIMIT 50";
  res.json(db.prepare(sql).all());
});

router.get("/public/:barcode", (req, res) => {
  const p = db
    .prepare(
      `SELECT p.id, p.barcode, p.name, p.unit, p.sell_price, p.expiry_date,
    p.discount_percent, p.is_hot, c.name category_name
    FROM products p LEFT JOIN categories c ON p.category_id=c.id
    WHERE p.barcode=? AND p.active=1`
    )
    .get(req.params.barcode);
  if (!p) return res.status(404).json({ error: "Không tìm thấy" });
  res.json(p);
});

router.get("/", auth, (req, res) => {
  res.json(
    db
      .prepare(
        `SELECT p.*, c.name category_name, s.name supplier_name
    FROM products p LEFT JOIN categories c ON p.category_id=c.id
    LEFT JOIN suppliers s ON p.supplier_id=s.id ORDER BY p.id DESC`
      )
      .all()
  );
});

router.get("/export.csv", auth, (req, res) => {
  const rows = db
    .prepare(
      `SELECT p.barcode,p.name,c.name category,s.name supplier,p.unit,
    p.cost_price,p.sell_price,p.vat,p.expiry_date,p.min_stock,p.max_stock,p.discount_percent,p.is_hot
    FROM products p LEFT JOIN categories c ON p.category_id=c.id
    LEFT JOIN suppliers s ON p.supplier_id=s.id WHERE p.active=1`
    )
    .all();
  const head =
    "barcode,name,category,supplier,unit,cost_price,sell_price,vat,expiry_date,min_stock,max_stock,discount_percent,is_hot";
  const lines = rows.map((r) =>
    Object.values(r)
      .map((v) => `"${String(v ?? "").replace(/"/g, '""')}"`)
      .join(",")
  );
  res.setHeader("Content-Type", "text/csv; charset=utf-8");
  res.setHeader("Content-Disposition", 'attachment; filename="products.csv"');
  res.send("\uFEFF" + head + "\n" + lines.join("\n"));
});

router.post(
  "/",
  auth,
  requireRole("admin", "manager", "warehouse"),
  (req, res) => {
    const {
      barcode,
      name,
      category_id,
      supplier_id,
      unit,
      cost_price,
      sell_price,
      vat,
      expiry_date,
      min_stock,
      max_stock,
      discount_percent,
      is_hot,
      image,
    } = req.body;
    if (!barcode || !name)
      return res.status(400).json({ error: "Thiếu mã/tên" });
    try {
      const r = db
        .prepare(
          `INSERT INTO products (barcode,name,category_id,supplier_id,unit,
      cost_price,sell_price,vat,expiry_date,min_stock,max_stock,discount_percent,is_hot,image)
      VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?)`
        )
        .run(
          barcode,
          name,
          category_id || null,
          supplier_id || null,
          unit || "cái",
          cost_price || 0,
          sell_price || 0,
          vat || 0,
          expiry_date || null,
          min_stock || 5,
          max_stock || 1000,
          Number(discount_percent) || 0,
          is_hot ? 1 : 0,
          image || null
        );
      res.json({ id: r.lastInsertRowid });
    } catch (e) {
      res.status(400).json({ error: e.message });
    }
  }
);
router.get("/:id", auth, (req, res) => {
  const p = db.prepare("SELECT * FROM products WHERE id=?").get(req.params.id);
  if (!p) return res.status(404).json({ error: "Không tìm thấy" });
  res.json(p);
});

router.get("/barcode/:barcode", auth, (req, res) => {
  const p = db
    .prepare(
      `SELECT p.*, (SELECT SUM(quantity) FROM inventory WHERE product_id=p.id) stock
    FROM products p WHERE p.barcode=? AND p.active=1`
    )
    .get(req.params.barcode);
  if (!p) return res.status(404).json({ error: "Không tìm thấy" });
  res.json(p);
});

router.post(
  "/",
  auth,
  requireRole("admin", "manager", "warehouse"),
  (req, res) => {
    const {
      barcode,
      name,
      category_id,
      supplier_id,
      unit,
      cost_price,
      sell_price,
      vat,
      expiry_date,
      min_stock,
      max_stock,
      discount_percent,
      is_hot,
    } = req.body;
    if (!barcode || !name)
      return res.status(400).json({ error: "Thiếu mã/tên" });
    try {
      const r = db
        .prepare(
          `INSERT INTO products (barcode,name,category_id,supplier_id,unit,
      cost_price,sell_price,vat,expiry_date,min_stock,max_stock,discount_percent,is_hot)
      VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)`
        )
        .run(
          barcode,
          name,
          category_id || null,
          supplier_id || null,
          unit || "cái",
          cost_price || 0,
          sell_price || 0,
          vat || 0,
          expiry_date || null,
          min_stock || 5,
          max_stock || 1000,
          Number(discount_percent) || 0,
          is_hot ? 1 : 0
        );
      res.json({ id: r.lastInsertRowid });
    } catch (e) {
      res.status(400).json({ error: e.message });
    }
  }
);

router.put(
  "/:id",
  auth,
  requireRole("admin", "manager", "warehouse"),
  (req, res) => {
    const {
      barcode,
      name,
      category_id,
      supplier_id,
      unit,
      cost_price,
      sell_price,
      vat,
      expiry_date,
      min_stock,
      max_stock,
      active,
      discount_percent,
      is_hot,
      image,
    } = req.body;
    try {
      db.prepare(
        `UPDATE products SET barcode=?, name=?, category_id=?, supplier_id=?, unit=?,
      cost_price=?, sell_price=?, vat=?, expiry_date=?, min_stock=?, max_stock=?, active=?,
      discount_percent=?, is_hot=?, image=? WHERE id=?`
      ).run(
        barcode,
        name,
        category_id || null,
        supplier_id || null,
        unit || "cái",
        cost_price || 0,
        sell_price || 0,
        vat || 0,
        expiry_date || null,
        min_stock || 5,
        max_stock || 1000,
        active === undefined ? 1 : active,
        Number(discount_percent) || 0,
        is_hot ? 1 : 0,
        image || null,
        req.params.id
      );
      res.json({ message: "OK" });
    } catch (e) {
      res.status(400).json({ error: e.message });
    }
  }
);

router.delete("/:id", auth, requireRole("admin", "manager"), (req, res) => {
  db.prepare("UPDATE products SET active=0 WHERE id=?").run(req.params.id);
  res.json({ message: "OK" });
});

module.exports = router;
