const db = require("./database");

console.log("=== DANH SÁCH ĐƠN HÀNG ===");
const orders = db.prepare("SELECT * FROM orders").all();

if (orders.length === 0) {
  console.log("❌ KHÔNG CÓ ĐƠN HÀNG NÀO TRONG DATABASE!");
  console.log("=> Lỗi nằm ở phía trang Shop (nút Đặt hàng chưa lưu được).");
} else {
  console.log(`✅ Tìm thấy ${orders.length} đơn hàng:`);
  orders.forEach((o) => {
    console.log(
      `- Mã đơn: ${o.order_code} | Trạng thái: ${o.status} | Tổng tiền: ${o.total} | Khách ID: ${o.customer_id}`
    );
  });
}
