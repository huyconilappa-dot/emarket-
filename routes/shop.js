const express = require("express");
const db = require("../database");
const { auth, optionalAuth } = require("../middleware/auth");
const { validatePromo } = require("./promotions");
const router = express.Router();

router.get("/categories", (req, res) => {
  res.json(
    db
      .prepare(
        `SELECT c.*, (SELECT COUNT(*) FROM products WHERE category_id=c.id AND active=1) count
    FROM categories c ORDER BY c.id`
      )
      .all()
  );
});

router.get("/products", (req, res) => {
  const { q, category_id, sort } = req.query;
  let sql = `SELECT p.id, p.barcode, p.name, p.unit, p.sell_price, p.expiry_date,
    p.discount_percent, p.is_hot, p.image, c.id category_id, c.name category_name,
    COALESCE((SELECT SUM(oi.quantity) FROM order_items oi JOIN orders o ON oi.order_id=o.id
      WHERE oi.product_id=p.id AND o.status='completed'), 0) sold
    FROM products p LEFT JOIN categories c ON p.category_id=c.id WHERE p.active=1`;
  const params = [];
  if (q) {
    sql += " AND (p.name LIKE ? OR p.barcode LIKE ?)";
    params.push(`%${q}%`, `%${q}%`);
  }
  if (category_id) {
    sql += " AND p.category_id=?";
    params.push(category_id);
  }
  if (sort === "price_asc") sql += " ORDER BY p.sell_price ASC";
  else if (sort === "price_desc") sql += " ORDER BY p.sell_price DESC";
  else if (sort === "sold") sql += " ORDER BY sold DESC";
  else sql += " ORDER BY p.is_hot DESC, p.id DESC";
  sql += " LIMIT 200";
  res.json(db.prepare(sql).all(...params));
});

router.get("/products/:id", (req, res) => {
  const p = db
    .prepare(
      `SELECT p.*, c.name category_name, s.name supplier_name,
    COALESCE((SELECT SUM(oi.quantity) FROM order_items oi JOIN orders o ON oi.order_id=o.id
      WHERE oi.product_id=p.id AND o.status='completed'), 0) sold
    FROM products p LEFT JOIN categories c ON p.category_id=c.id
    LEFT JOIN suppliers s ON p.supplier_id=s.id
    WHERE p.id=? AND p.active=1`
    )
    .get(req.params.id);
  if (!p) return res.status(404).json({ error: "Không tồn tại" });
  p.related = db
    .prepare(
      `SELECT id, name, sell_price, unit, discount_percent, is_hot, image
    FROM products WHERE category_id=? AND id<>? AND active=1 LIMIT 6`
    )
    .all(p.category_id, p.id);
  res.json(p);
});

router.post("/orders", optionalAuth, (req, res) => {
  try {
    const {
      customer_name,
      customer_phone,
      customer_address,
      items,
      note,
      promo_code,
    } = req.body;
    if (!items || !items.length)
      return res.status(400).json({ error: "Giỏ trống" });
    if (!customer_name || !customer_name.trim())
      return res.status(400).json({ error: "Thiếu tên" });
    const phone = (customer_phone || "").replace(/\s/g, "");
    if (!/^0\d{9,10}$/.test(phone))
      return res.status(400).json({ error: "SĐT sai" });

    const tx = db.transaction(() => {
      let customer_id = null,
        customer = null;

      if (req.user && req.user.type === "customer") {
        customer = db
          .prepare("SELECT * FROM customers WHERE id=?")
          .get(req.user.id);
        if (customer) {
          customer_id = customer.id;
          if (customer_address && customer_address !== customer.address) {
            db.prepare("UPDATE customers SET address=? WHERE id=?").run(
              customer_address,
              customer.id
            );
          }
        }
      }

      if (!customer_id) {
        customer = db
          .prepare("SELECT * FROM customers WHERE phone=?")
          .get(phone);
        if (customer) {
          customer_id = customer.id;
          if (customer_address && !customer.address) {
            db.prepare("UPDATE customers SET address=? WHERE id=?").run(
              customer_address,
              customer.id
            );
          }
        } else {
          const cnt = db.prepare("SELECT COUNT(*) c FROM customers").get().c;
          const r = db
            .prepare(
              `INSERT INTO customers (code,fullname,phone,address,customer_type_id)
            VALUES (?,?,?,?,1)`
            )
            .run(
              "KH" + String(cnt + 1).padStart(3, "0"),
              customer_name.trim(),
              phone,
              customer_address || null
            );
          customer_id = r.lastInsertRowid;
        }
      }

      let subtotal = 0;
      const lines = items.map((it) => {
        const p = db
          .prepare("SELECT * FROM products WHERE id=? AND active=1")
          .get(it.product_id);
        if (!p) throw new Error("SP không tồn tại");
        let price = p.sell_price;
        if (p.discount_percent > 0)
          price = Math.round((price * (100 - p.discount_percent)) / 100);
        const cp = db
          .prepare(
            "SELECT price FROM customer_prices WHERE customer_id=? AND product_id=?"
          )
          .get(customer_id, p.id);
        if (cp) price = cp.price;
        const total = price * it.quantity;
        subtotal += total;
        return {
          product_id: p.id,
          product_name: p.name,
          quantity: it.quantity,
          unit_price: price,
          total_price: total,
        };
      });

      let discount = 0;
      const ct = db
        .prepare(
          `SELECT ct.discount_percent FROM customers c
        JOIN customer_types ct ON c.customer_type_id=ct.id WHERE c.id=?`
        )
        .get(customer_id);
      if (ct && ct.discount_percent)
        discount = (subtotal * ct.discount_percent) / 100;

      let promo_discount = 0,
        appliedPromo = null;
      if (promo_code) {
        const v = validatePromo(promo_code, subtotal, phone);
        if (v.error) throw new Error(v.error);
        promo_discount = v.discount;
        appliedPromo = v;
      }
      const finalTotal = Math.max(0, subtotal - discount - promo_discount);

      const code = genCode();
      const ins = db
        .prepare(
          `INSERT INTO orders (order_code,customer_id,order_type,status,
        subtotal,discount,total,payment_method,note,promo_code,promo_discount)
        VALUES (?,?,'online','pending',?,?,?,'COD',?,?,?)`
        )
        .run(
          code,
          customer_id,
          subtotal,
          discount + promo_discount,
          finalTotal,
          note || null,
          appliedPromo ? appliedPromo.code : null,
          promo_discount
        );
      const orderId = ins.lastInsertRowid;

      const insItem = db.prepare(`INSERT INTO order_items
        (order_id,product_id,product_name,quantity,unit_price,total_price) VALUES (?,?,?,?,?,?)`);
      lines.forEach((l) =>
        insItem.run(
          orderId,
          l.product_id,
          l.product_name,
          l.quantity,
          l.unit_price,
          l.total_price
        )
      );

      if (appliedPromo) {
        db.prepare(
          "UPDATE promotions SET used_count=used_count+1 WHERE id=?"
        ).run(appliedPromo.promo_id);
        db.prepare(
          "INSERT INTO promo_usages (promo_id,customer_id,order_id) VALUES (?,?,?)"
        ).run(appliedPromo.promo_id, customer_id, orderId);
      }
      return {
        orderId,
        code,
        subtotal,
        discount,
        promo_discount,
        total: finalTotal,
        promo_code: appliedPromo ? appliedPromo.code : null,
      };
    });

    const result = tx();
    res.json(result);
  } catch (e) {
    console.error("Lỗi đặt hàng:", e.message);
    res.status(400).json({ error: e.message });
  }
});
function genCode() {
  const c = db.prepare("SELECT COUNT(*) c FROM orders").get().c;
  return "DH" + String(c + 1).padStart(6, "0");
}

router.post("/orders", optionalAuth, (req, res) => {
  try {
    const {
      customer_name,
      customer_phone,
      customer_address,
      items,
      note,
      promo_code,
    } = req.body;
    if (!items || !items.length)
      return res.status(400).json({ error: "Giỏ trống" });
    if (!customer_name || !customer_name.trim())
      return res.status(400).json({ error: "Thiếu tên" });
    const phone = (customer_phone || "").replace(/\s/g, "");
    if (!/^0\d{9,10}$/.test(phone))
      return res.status(400).json({ error: "SĐT sai" });

    const tx = db.transaction(() => {
      let customer_id = null,
        customer = null;

      if (req.user && req.user.type === "customer") {
        customer = db
          .prepare("SELECT * FROM customers WHERE id=?")
          .get(req.user.id);
        if (customer) {
          customer_id = customer.id;
          if (customer_address && customer_address !== customer.address) {
            db.prepare("UPDATE customers SET address=? WHERE id=?").run(
              customer_address,
              customer.id
            );
          }
        }
      }

      if (!customer_id) {
        customer = db
          .prepare("SELECT * FROM customers WHERE phone=?")
          .get(phone);
        if (customer) {
          customer_id = customer.id;
          if (customer_address && !customer.address) {
            db.prepare("UPDATE customers SET address=? WHERE id=?").run(
              customer_address,
              customer.id
            );
          }
        } else {
          const cnt = db.prepare("SELECT COUNT(*) c FROM customers").get().c;
          const r = db
            .prepare(
              `INSERT INTO customers (code,fullname,phone,address,customer_type_id)
            VALUES (?,?,?,?,1)`
            )
            .run(
              "KH" + String(cnt + 1).padStart(3, "0"),
              customer_name.trim(),
              phone,
              customer_address || null
            );
          customer_id = r.lastInsertRowid;
        }
      }

      let subtotal = 0;
      const lines = items.map((it) => {
        const p = db
          .prepare("SELECT * FROM products WHERE id=? AND active=1")
          .get(it.product_id);
        if (!p) throw new Error("SP không tồn tại");
        let price = p.sell_price;
        if (p.discount_percent > 0)
          price = Math.round((price * (100 - p.discount_percent)) / 100);
        const cp = db
          .prepare(
            "SELECT price FROM customer_prices WHERE customer_id=? AND product_id=?"
          )
          .get(customer_id, p.id);
        if (cp) price = cp.price;
        const total = price * it.quantity;
        subtotal += total;
        return {
          product_id: p.id,
          product_name: p.name,
          quantity: it.quantity,
          unit_price: price,
          total_price: total,
        };
      });

      let discount = 0;
      const ct = db
        .prepare(
          `SELECT ct.discount_percent FROM customers c
        JOIN customer_types ct ON c.customer_type_id=ct.id WHERE c.id=?`
        )
        .get(customer_id);
      if (ct && ct.discount_percent)
        discount = (subtotal * ct.discount_percent) / 100;

      let promo_discount = 0,
        appliedPromo = null;
      if (promo_code) {
        const v = validatePromo(promo_code, subtotal, phone);
        if (v.error) throw new Error(v.error);
        promo_discount = v.discount;
        appliedPromo = v;
      }
      const finalTotal = Math.max(0, subtotal - discount - promo_discount);

      const code = genCode();
      const ins = db
        .prepare(
          `INSERT INTO orders (order_code,customer_id,order_type,status,
        subtotal,discount,total,payment_method,note,promo_code,promo_discount)
        VALUES (?,?,'online','pending',?,?,?,'COD',?,?,?)`
        )
        .run(
          code,
          customer_id,
          subtotal,
          discount + promo_discount,
          finalTotal,
          note || null,
          appliedPromo ? appliedPromo.code : null,
          promo_discount
        );
      const orderId = ins.lastInsertRowid;

      const insItem = db.prepare(`INSERT INTO order_items
        (order_id,product_id,product_name,quantity,unit_price,total_price) VALUES (?,?,?,?,?,?)`);
      lines.forEach((l) =>
        insItem.run(
          orderId,
          l.product_id,
          l.product_name,
          l.quantity,
          l.unit_price,
          l.total_price
        )
      );

      if (appliedPromo) {
        db.prepare(
          "UPDATE promotions SET used_count=used_count+1 WHERE id=?"
        ).run(appliedPromo.promo_id);
        db.prepare(
          "INSERT INTO promo_usages (promo_id,customer_id,order_id) VALUES (?,?,?)"
        ).run(appliedPromo.promo_id, customer_id, orderId);
      }
      return {
        orderId,
        code,
        subtotal,
        discount,
        promo_discount,
        total: finalTotal,
        promo_code: appliedPromo ? appliedPromo.code : null,
      };
    });

    const result = tx();
    res.json(result);
  } catch (e) {
    console.error("Lỗi đặt hàng:", e.message);
    res.status(400).json({ error: e.message });
  }
});

router.get("/track", (req, res) => {
  const phone = (req.query.phone || "").replace(/\s/g, "");
  if (!phone) return res.status(400).json({ error: "Nhập SĐT" });
  const customer = db
    .prepare("SELECT * FROM customers WHERE phone=?")
    .get(phone);
  if (!customer) return res.json({ customer: null, orders: [] });
  const orders = db
    .prepare(
      `SELECT id, order_code, status, subtotal, discount, total,
    payment_method, note, created_at, updated_at, promo_code, promo_discount
    FROM orders WHERE customer_id=? AND order_type='online' ORDER BY id DESC LIMIT 50`
    )
    .all(customer.id);
  orders.forEach((o) => {
    o.items = db
      .prepare(
        "SELECT product_name, quantity, unit_price, total_price FROM order_items WHERE order_id=?"
      )
      .all(o.id);
  });
  res.json({
    customer: { fullname: customer.fullname, phone: customer.phone },
    orders,
  });
});

router.get("/my-orders", auth, (req, res) => {
  if (req.user.type !== "customer")
    return res.status(403).json({ error: "Chỉ khách" });
  const orders = db
    .prepare(
      `SELECT id, order_code, status, subtotal, discount, total,
    promo_code, promo_discount, payment_method, note, created_at, updated_at
    FROM orders WHERE customer_id=? AND order_type='online' ORDER BY id DESC LIMIT 100`
    )
    .all(req.user.id);
  orders.forEach((o) => {
    o.items = db
      .prepare(
        "SELECT product_name, quantity, unit_price, total_price FROM order_items WHERE order_id=?"
      )
      .all(o.id);
  });
  res.json(orders);
});

router.get("/my-profile", auth, (req, res) => {
  if (req.user.type !== "customer")
    return res.status(403).json({ error: "Chỉ khách" });
  const c = db
    .prepare(
      `SELECT id,code,fullname,phone,email,address,loyalty_card,
    loyalty_points,total_spent,created_at FROM customers WHERE id=?`
    )
    .get(req.user.id);
  if (!c) return res.status(404).json({ error: "Không có" });
  res.json(c);
});

router.put("/update-profile", auth, (req, res) => {
  if (req.user.type !== "customer")
    return res.status(403).json({ error: "Chỉ khách" });
  const { fullname, email, address } = req.body;
  if (!fullname || !fullname.trim())
    return res.status(400).json({ error: "Thiếu tên" });
  db.prepare(
    "UPDATE customers SET fullname=?, email=?, address=? WHERE id=?"
  ).run(fullname.trim(), email || null, address || null, req.user.id);
  res.json({ message: "OK" });
});

module.exports = router;
