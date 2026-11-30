const API = "/api";
const token = () => localStorage.getItem("token");
const currentUser = () => JSON.parse(localStorage.getItem("user") || "null");
const getAuthHeaders = () => ({
  "Content-Type": "application/json",
  Authorization: "Bearer " + token(),
});

async function api(path, method = "GET", body = null) {
  const opts = { method, headers: getAuthHeaders() };
  if (body) opts.body = JSON.stringify(body);

  const res = await fetch(API + path, opts);

  // Nếu lỗi 401 (Hết phiên) thì mới đá về trang đăng nhập
  if (res.status === 401) {
    logout();
    return null;
  }

  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(data.error || "Lỗi máy chủ");
  return data;
}

function logout() {
  localStorage.removeItem("token");
  localStorage.removeItem("user");
  location.href = "/login.html";
}

function requireAuth() {
  if (!token()) {
    location.href = "/login.html";
    return false;
  }
  return true;
}

function showToast(msg, isError = false) {
  const t = document.getElementById("toast");
  if (!t) return alert(msg);
  t.textContent = msg;
  t.className = "toast" + (isError ? " error" : "");
  t.style.display = "block";
  if (t.timeoutId) clearTimeout(t.timeoutId);
  t.timeoutId = setTimeout(() => {
    t.style.display = "none";
  }, 2500);
}
window.showToast = showToast;

const formatMoney = (n) => Number(n || 0).toLocaleString("vi-VN") + "đ";

function formatDate(s) {
  if (!s) return "";
  const d = new Date(s.replace(" ", "T"));
  if (isNaN(d)) return s;
  return (
    d.toLocaleDateString("vi-VN") +
    " " +
    d.toLocaleTimeString("vi-VN", { hour: "2-digit", minute: "2-digit" })
  );
}

function statusBadge(s) {
  const map = {
    pending: ["Chờ xử lý", "badge-pending"],
    processing: ["Đang xử lý", "badge-processing"],
    completed: ["Hoàn tất", "badge-completed"],
    cancelled: ["Đã hủy", "badge-cancelled"],
  };
  const [t, c] = map[s] || [s, ""];
  return `<span class="badge ${c}">${t}</span>`;
}

function renderNav(active) {
  const u = currentUser();
  if (!u) return "";
  const items = [
    {
      key: "dashboard",
      label: "🏠 Tổng quan",
      href: "/dashboard.html",
      roles: ["admin", "manager", "cashier", "warehouse", "accountant"],
    },
    {
      key: "orders",
      label: "📦 Đơn hàng",
      href: "/orders.html",
      roles: ["admin", "manager", "cashier", "accountant"],
    },
    {
      key: "products",
      label: "🏷️ Hàng hóa",
      href: "/products.html",
      roles: ["admin", "manager", "warehouse", "cashier"],
    },
    {
      key: "customers",
      label: "👥 Khách hàng",
      href: "/customers.html",
      roles: ["admin", "manager", "cashier"],
    },
    {
      key: "inventory",
      label: "📥 Nhập hàng",
      href: "/inventory.html",
      roles: ["admin", "manager", "warehouse"],
    },
    {
      key: "catalog",
      label: "📁 Danh mục",
      href: "/catalog.html",
      roles: ["admin", "manager", "warehouse"],
    },
    {
      key: "promotions",
      label: "🎟️ Mã KM",
      href: "/promotions.html",
      roles: ["admin", "manager"],
    },
    {
      key: "reports",
      label: "📊 Báo cáo",
      href: "/reports.html",
      roles: ["admin", "manager", "accountant"],
    },
    {
      key: "users",
      label: "🔑 Người dùng",
      href: "/users.html",
      roles: ["admin"],
    },
  ];
  return `
    <div class="topbar">
      <div class="logo">🛒 eMarket</div>
      <div class="user">
        <span>${u.fullname} (${u.role})</span>
        <button onclick="logout()">Đăng xuất</button>
      </div>
    </div>
    <nav class="nav">
      ${items
        .filter((i) => i.roles.includes(u.role))
        .map(
          (i) =>
            `<a href="${i.href}" class="${i.key === active ? "active" : ""}">${
              i.label
            }</a>`
        )
        .join("")}
    </nav>
    <div class="toast" id="toast"></div>
  `;
}
