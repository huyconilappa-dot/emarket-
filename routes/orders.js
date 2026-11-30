const express = require("express");
const db = require("../database");
const { auth, requireRole } = require("../middleware/auth");
const router = express.Router();

// Lấy danh sách đơn hàng
router.get("/", auth, (req, res) => {
  const { status, type } = req.query;
  let sql = `SELECT o.*, c.fullname customer_name, c.phone customer_phone
    FROM orders o LEFT JOIN customers c ON o.customer_id=c.id WHERE 1=1`;
  const params = [];
  if (status) {
    sql += " AND o.status=?";
    params.push(status);
  }
  if (type) {
    sql += " AND o.order_type=?";
    params.push(type);
  }
  sql += " ORDER BY o.id DESC LIMIT 300";
  res.json(db.prepare(sql).all(...params));
});

// Lấy chi tiết 1 đơn hàng
router.get("/:id", auth, (req, res) => {
  const o = db
    .prepare(
      `SELECT o.*, c.fullname customer_name, c.phone customer_phone
    FROM orders o LEFT JOIN customers c ON o.customer_id=c.id WHERE o.id=?`
    )
    .get(req.params.id);
  if (!o) return res.status(404).json({ error: "Không tìm thấy" });
  o.items = db.prepare("SELECT * FROM order_items WHERE order_id=?").all(o.id);
  res.json(o);
});

// Cập nhật trạng thái đơn hàng
router.put(
  "/:id/status",
  auth,
  requireRole("admin", "manager", "cashier"),
  (req, res) => {
    const { status } = req.body;
    if (!["pending", "processing", "completed", "cancelled"].includes(status)) {
      return res.status(400).json({ error: "Trạng thái không hợp lệ" });
    }

    const o = db.prepare("SELECT * FROM orders WHERE id=?").get(req.params.id);
    if (!o) return res.status(404).json({ error: "Không tìm thấy đơn" });

    try {
      const tx = db.transaction(() => {
        // Chỉ trừ kho và cộng điểm khi đơn chuyển sang COMPLETED
        if (status === "completed" && o.status !== "completed") {
          const items = db
            .prepare("SELECT * FROM order_items WHERE order_id=?")
            .all(o.id);

          // Cập nhật kho (Trừ kho 1)
          items.forEach((it) => {
            const row = db
              .prepare(
                "SELECT * FROM inventory WHERE product_id=? AND warehouse_id=1"
              )
              .get(it.product_id);
            if (row && row.quantity >= it.quantity) {
              db.prepare(
                "UPDATE inventory SET quantity=quantity-? WHERE product_id=? AND warehouse_id=1"
              ).run(it.quantity, it.product_id);
              db.prepare(
                `INSERT INTO stock_movements (product_id,warehouse_id,type,quantity,ref_type,ref_id) VALUES (?,1,'export',?,?,?)`
              ).run(it.product_id, it.quantity, "order", o.id);
            }
          });

          // Cộng điểm & cấp thẻ thân thiết
          if (o.customer_id) {
            if (o.total >= 100000) {
              const c = db
                .prepare("SELECT * FROM customers WHERE id=?")
                .get(o.customer_id);
              if (c && !c.loyalty_card) {
                const card = "LT" + String(c.id).padStart(3, "0");
                db.prepare(
                  "UPDATE customers SET loyalty_card=?, customer_type_id=2 WHERE id=?"
                ).run(card, c.id);
              }
            }
            const points = Math.floor(o.total / 10000);
            db.prepare(
              "UPDATE customers SET loyalty_points=loyalty_points+?, total_spent=total_spent+? WHERE id=?"
            ).run(points, o.total, o.customer_id);
          }
        }

        // Cập nhật trạng thái
        db.prepare(
          "UPDATE orders SET status=?, updated_at=datetime('now','localtime') WHERE id=?"
        ).run(status, o.id);
      });

      tx();
      res.json({ message: "OK" });
    } catch (error) {
      console.error("Lỗi Backend:", error); // In ra lỗi chi tiết ở Git Bash
      res.status(500).json({ error: error.message });
    }
  }
);

module.exports = router;
