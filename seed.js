const db = require("./database");
const bcrypt = require("bcryptjs");

if (db.prepare("SELECT COUNT(*) c FROM users").get().c > 0) {
  console.log("DB đã có dữ liệu. Xóa emarket.db rồi chạy lại để reset.");
  process.exit(0);
}
const hash = (p) => bcrypt.hashSync(p, 10);

const iU = db.prepare(
  "INSERT INTO users (username,password,fullname,role) VALUES (?,?,?,?)"
);
iU.run("admin", hash("admin123"), "Quản trị viên", "admin");
iU.run("manager", hash("manager123"), "Quản lý siêu thị", "manager");
iU.run("cashier", hash("cashier123"), "Nguyễn Văn Thu Ngân", "cashier");
iU.run("warehouse", hash("warehouse123"), "Trần Thị Kho", "warehouse");
iU.run("accountant", hash("accountant123"), "Lê Văn Kế Toán", "accountant");

const iC = db.prepare("INSERT INTO categories (name,description) VALUES (?,?)");
[
  ["Thực phẩm khô", "Gạo mì đường"],
  ["Đồ uống", "Nước ngọt bia"],
  ["Sữa & bánh kẹo", "Sữa bánh"],
  ["Hóa mỹ phẩm", "Dầu gội xà phòng"],
  ["Gia vị", "Nước mắm tương"],
  ["Rau củ quả", "Rau củ tươi"],
  ["Thực phẩm tươi sống", "Thịt cá trứng"],
].forEach((c) => iC.run(c[0], c[1]));

const iS = db.prepare(
  "INSERT INTO suppliers (name,phone,address,email) VALUES (?,?,?,?)"
);
[
  ["Công ty Vissan", "0281234567", "TP.HCM", "vissan@vn"],
  ["Công ty Vinamilk", "0282345678", "TP.HCM", "vinamilk@vn"],
  ["Công ty Unilever", "0283456789", "TP.HCM", "unilever@vn"],
  ["Công ty Acecook", "0284567890", "TP.HCM", "acecook@vn"],
  ["Công ty Masan", "0285678901", "TP.HCM", "masan@vn"],
].forEach((s) => iS.run(...s));

const iW = db.prepare("INSERT INTO warehouses (name,address) VALUES (?,?)");
iW.run("Kho Quận 1", "Quận 1, TP.HCM");
iW.run("Kho Quận 7", "Quận 7, TP.HCM");
iW.run("Kho Trung tâm", "Bình Thạnh, TP.HCM");

const iCT = db.prepare(
  "INSERT INTO customer_types (name,discount_percent) VALUES (?,?)"
);
[
  ["Khách thường", 0],
  ["Khách thân thiết", 5],
  ["Khách VIP", 10],
  ["Khách sỉ", 15],
].forEach((t) => iCT.run(t[0], t[1]));

// 30 sản phẩm: [barcode,name,cat,sup,unit,cost,sell,vat,expiry,min,max,discount,hot]
const P = [
  [
    "8935006510012",
    "Gạo ST25 túi 5kg",
    1,
    5,
    "túi",
    150000,
    180000,
    0,
    "2027-12-31",
    10,
    500,
    10,
    1,
  ],
  [
    "8935006510029",
    "Mì Hảo Hảo gói",
    1,
    4,
    "gói",
    3500,
    4500,
    0,
    "2027-06-30",
    50,
    2000,
    0,
    0,
  ],
  [
    "8935006510036",
    "Đường Biên Hòa 1kg",
    1,
    5,
    "gói",
    18000,
    22000,
    0,
    "2027-08-31",
    30,
    800,
    0,
    0,
  ],
  [
    "8935006510043",
    "Dầu ăn Tường An 1L",
    1,
    5,
    "chai",
    40000,
    48000,
    0,
    "2027-09-30",
    20,
    600,
    5,
    0,
  ],
  [
    "8935006510050",
    "Mì chính Ajinomoto 400g",
    1,
    5,
    "gói",
    22000,
    28000,
    0,
    "2027-09-30",
    20,
    500,
    0,
    0,
  ],
  [
    "8935006510067",
    "Nước ngọt Coca 1.5L",
    2,
    3,
    "chai",
    15000,
    20000,
    0,
    "2027-11-30",
    25,
    700,
    10,
    1,
  ],
  [
    "8935006510074",
    "Bia Tiger lon 330ml",
    2,
    3,
    "lon",
    14000,
    18000,
    0,
    "2027-07-31",
    30,
    900,
    0,
    0,
  ],
  [
    "8935006510081",
    "Nước suối Aquafina 500ml",
    2,
    3,
    "chai",
    4000,
    6000,
    0,
    "2027-12-31",
    100,
    3000,
    0,
    0,
  ],
  [
    "8935006510098",
    "Trà xanh 0 độ 500ml",
    2,
    3,
    "chai",
    8000,
    10000,
    0,
    "2027-10-31",
    40,
    1000,
    15,
    0,
  ],
  [
    "8935006510104",
    "Cà phê G7 hộp 18 gói",
    2,
    5,
    "hộp",
    38000,
    45000,
    0,
    "2027-09-30",
    15,
    400,
    0,
    0,
  ],
  [
    "8935006510111",
    "Sữa tươi Vinamilk 1L",
    3,
    2,
    "hộp",
    26000,
    32000,
    0,
    "2027-03-31",
    40,
    1000,
    0,
    1,
  ],
  [
    "8935006510128",
    "Bánh Chocopie hộp 12c",
    3,
    2,
    "hộp",
    45000,
    55000,
    0,
    "2027-05-31",
    15,
    400,
    10,
    0,
  ],
  [
    "8935006510135",
    "Sữa chua Vinamilk lốc 4",
    3,
    2,
    "lốc",
    24000,
    28000,
    0,
    "2027-04-30",
    20,
    500,
    0,
    0,
  ],
  [
    "8935006510142",
    "Bánh mì Sandwich",
    3,
    4,
    "gói",
    15000,
    22000,
    0,
    "2027-04-30",
    15,
    300,
    0,
    0,
  ],
  [
    "8935006510159",
    "Sữa đặc Ông Thọ 380g",
    3,
    2,
    "hộp",
    21000,
    25000,
    0,
    "2027-08-31",
    30,
    600,
    5,
    0,
  ],
  [
    "8935006510166",
    "Dầu gội Clear 400ml",
    4,
    3,
    "chai",
    75000,
    95000,
    0,
    "2028-01-31",
    10,
    300,
    15,
    1,
  ],
  [
    "8935006510173",
    "Xà phòng Lifebuoy 90g",
    4,
    3,
    "cái",
    12000,
    16000,
    0,
    "2028-02-28",
    20,
    500,
    0,
    0,
  ],
  [
    "8935006510180",
    "Kem đánh răng P/S 180g",
    4,
    3,
    "tuýp",
    22000,
    28000,
    0,
    "2028-03-31",
    20,
    500,
    0,
    0,
  ],
  [
    "8935006510197",
    "Bột giặt Omo 3kg",
    4,
    3,
    "túi",
    120000,
    145000,
    0,
    "2028-06-30",
    10,
    300,
    5,
    0,
  ],
  [
    "8935006510203",
    "Nước mắm Nam Ngư 500ml",
    5,
    5,
    "chai",
    30000,
    38000,
    0,
    "2027-10-31",
    20,
    500,
    0,
    0,
  ],
  [
    "8935006510210",
    "Tương ớt Chinsu 250g",
    5,
    5,
    "chai",
    18000,
    24000,
    0,
    "2027-08-31",
    25,
    600,
    0,
    1,
  ],
  [
    "8935006510227",
    "Hạt nêm Knorr 400g",
    5,
    5,
    "gói",
    26000,
    32000,
    0,
    "2027-09-30",
    20,
    500,
    0,
    0,
  ],
  [
    "8935006510234",
    "Dầu hào Maggi 350g",
    5,
    5,
    "chai",
    28000,
    35000,
    0,
    "2027-10-31",
    20,
    400,
    10,
    0,
  ],
  [
    "8935006510241",
    "Cà chua Đà Lạt 500g",
    6,
    1,
    "gói",
    14000,
    18000,
    0,
    "2027-03-31",
    20,
    200,
    0,
    1,
  ],
  [
    "8935006510258",
    "Táo Envy 1kg",
    6,
    1,
    "kg",
    72000,
    89000,
    0,
    "2027-05-31",
    10,
    100,
    10,
    0,
  ],
  [
    "8935006510265",
    "Cải xanh 500g",
    6,
    1,
    "gói",
    9000,
    12000,
    0,
    "2027-03-31",
    15,
    150,
    0,
    0,
  ],
  [
    "8935006510272",
    "Cà rốt Đà Lạt 500g",
    6,
    1,
    "gói",
    11000,
    15000,
    0,
    "2027-04-30",
    15,
    150,
    0,
    0,
  ],
  [
    "8935006510289",
    "Thịt ba chỉ heo 500g",
    7,
    1,
    "gói",
    80000,
    95000,
    0,
    "2027-03-31",
    10,
    80,
    0,
    1,
  ],
  [
    "8935006510296",
    "Cá hồi phi lê 300g",
    7,
    1,
    "gói",
    120000,
    145000,
    0,
    "2027-03-31",
    8,
    60,
    15,
    0,
  ],
  [
    "8935006510302",
    "Trứng gà ta hộp 10 quả",
    7,
    1,
    "hộp",
    28000,
    35000,
    0,
    "2027-04-30",
    20,
    150,
    0,
    0,
  ],
];
const iP =
  db.prepare(`INSERT INTO products (barcode,name,category_id,supplier_id,unit,
  cost_price,sell_price,vat,expiry_date,min_stock,max_stock,discount_percent,is_hot)
  VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)`);
const iI = db.prepare(
  "INSERT INTO inventory (product_id,warehouse_id,quantity) VALUES (?,?,?)"
);
P.forEach((p) => {
  const r = iP.run(...p);
  const pid = r.lastInsertRowid;
  iI.run(pid, 1, 80 + Math.floor(Math.random() * 50));
  iI.run(pid, 2, 40 + Math.floor(Math.random() * 30));
  iI.run(pid, 3, 150 + Math.floor(Math.random() * 100));
});

// ĐÃ SỬA: Khách hàng mới toàn bộ về 0 điểm, 0 tổng chi, không có thẻ
const iCu =
  db.prepare(`INSERT INTO customers (code,fullname,phone,password,email,address,
  customer_type_id,loyalty_card,loyalty_points,total_spent) VALUES (?,?,?,?,?,?,?,?,?,?)`);
const cpw = hash("123456");
iCu.run(
  "KH001",
  "Nguyễn Văn A",
  "0901234567",
  cpw,
  "a@email.com",
  "Q1, TP.HCM",
  1,
  null,
  0,
  0
);
iCu.run(
  "KH002",
  "Trần Thị B",
  "0902345678",
  cpw,
  "b@email.com",
  "Q2, TP.HCM",
  1,
  null,
  0,
  0
);
iCu.run(
  "KH003",
  "Lê Văn C",
  "0903456789",
  cpw,
  "c@email.com",
  "Q3, TP.HCM",
  1,
  null,
  0,
  0
);
iCu.run(
  "KH004",
  "Phạm Thị D",
  "0904567890",
  cpw,
  "d@email.com",
  "Q4, TP.HCM",
  1,
  null,
  0,
  0
);
iCu.run(
  "KH005",
  "Hoàng Văn E",
  "0905678901",
  cpw,
  "e@email.com",
  "Q5, TP.HCM",
  1,
  null,
  0,
  0
);

const iPr = db.prepare(`INSERT INTO promotions (code,description,discount_type,
  discount_value,min_order_value,max_discount,usage_limit,start_date,end_date)
  VALUES (?,?,?,?,?,?,?,?,?)`);
iPr.run(
  "WELCOME10",
  "Giảm 10% khách mới",
  "percent",
  10,
  100000,
  50000,
  100,
  "2026-01-01",
  "2026-12-31"
);
iPr.run(
  "SHIP30K",
  "Giảm 30.000đ",
  "fixed",
  30000,
  200000,
  null,
  500,
  "2026-01-01",
  "2026-12-31"
);
iPr.run(
  "VIP20",
  "VIP giảm 20%",
  "percent",
  20,
  500000,
  200000,
  50,
  "2026-01-01",
  "2026-12-31"
);

const iCp = db.prepare(
  "INSERT INTO customer_prices (customer_id,product_id,price) VALUES (?,?,?)"
);
iCp.run(3, 1, 165000);
iCp.run(3, 2, 4000);

console.log("✅ Seed OK: 30 sản phẩm, 7 danh mục, khách mới 0 điểm");
console.log("👨‍💼 admin/admin123 · manager/manager123 · cashier/cashier123");
console.log("👤 Khách: 0901234567/123456");
