const jwt = require("jsonwebtoken");
const SECRET = "emarket-secret-key-2026";

function auth(req, res, next) {
  const h = req.headers.authorization;
  if (!h || !h.startsWith("Bearer ")) {
    return res.status(401).json({ error: "Chưa đăng nhập" });
  }
  try {
    const token = h.split(" ")[1];
    req.user = jwt.verify(token, SECRET);
    next();
  } catch (err) {
    return res.status(401).json({ error: "Phiên đăng nhập hết hạn" });
  }
}

function requireRole(...roles) {
  return (req, res, next) => {
    if (!req.user) return res.status(401).json({ error: "Chưa đăng nhập" });
    if (req.user.type === "customer" && !roles.includes("customer")) {
      return res.status(403).json({ error: "Bạn không có quyền truy cập" });
    }
    if (!roles.includes(req.user.role)) {
      return res.status(403).json({ error: "Không có quyền truy cập" });
    }
    next();
  };
}

// Hàm optionalAuth: Nếu có token thì giải mã, không có cũng không sao
function optionalAuth(req, res, next) {
  const h = req.headers.authorization;
  if (h && h.startsWith("Bearer ")) {
    try {
      const token = h.split(" ")[1];
      req.user = jwt.verify(token, SECRET);
    } catch (err) {
      // Token lỗi hoặc hết hạn thì bỏ qua, coi như khách vãng lai
    }
  }
  next();
}

module.exports = { auth, requireRole, optionalAuth, SECRET };
