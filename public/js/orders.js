if (!requireAuth()) throw 0;
document.getElementById("nav").innerHTML = renderNav("orders");

async function load() {
  const st = document.getElementById("fs").value;
  const tbody = document.getElementById("orderBody");
  tbody.innerHTML =
    '<tr><td colspan="6" style="text-align:center; padding: 20px;">Đang tải dữ liệu...</td></tr>';

  try {
    const url = "/orders" + (st ? "?status=" + st : "");
    const rows = await api(url);

    if (!rows || rows.length === 0) {
      tbody.innerHTML =
        '<tr><td colspan="6" style="text-align:center; color:#888;">Không có đơn hàng nào.</td></tr>';
      return;
    }

    tbody.innerHTML = rows
      .map(
        (o) => `
      <tr>
        <td><b>${o.order_code}</b></td>
        <td>${o.customer_name || "Khách lẻ"}</td>
        <td class="num">${formatMoney(o.total)}</td>
        <td>${statusBadge(o.status)}</td>
        <td>${formatDate(o.created_at)}</td>
        <td><button class="btn btn-sm" onclick="viewD(${
          o.id
        })">Chi tiết</button></td>
      </tr>
    `
      )
      .join("");
  } catch (e) {
    tbody.innerHTML = `<tr><td colspan="6" style="text-align:center; color:red;">Lỗi tải dữ liệu: ${e.message}</td></tr>`;
    console.error(e);
  }
}

async function viewD(id) {
  try {
    const o = await api("/orders/" + id);
    document.getElementById("mb").innerHTML = `
      <h3>Đơn ${o.order_code}</h3>
      <p><b>Khách:</b> ${o.customer_name || "Khách lẻ"} ${
      o.customer_phone ? "- " + o.customer_phone : ""
    }</p>
      <p><b>Trạng thái:</b> ${statusBadge(o.status)}</p>
      ${
        o.promo_code
          ? `<p style="color:#16a34a"><b>Mã KM:</b> ${
              o.promo_code
            } (-${formatMoney(o.promo_discount)})</p>`
          : ""
      }
      
      <table style="margin-top:12px">
        <thead><tr><th>SP</th><th class="num">SL</th><th class="num">Đơn giá</th><th class="num">T.Tiền</th></tr></thead>
        <tbody>
          ${o.items
            .map(
              (it) => `
            <tr><td>${it.product_name}</td><td class="num">${it.quantity}</td>
            <td class="num">${formatMoney(
              it.unit_price
            )}</td><td class="num">${formatMoney(it.total_price)}</td></tr>
          `
            )
            .join("")}
        </tbody>
      </table>
      <p style="text-align:right;margin-top:12px;font-size:18px"><b>Tổng: ${formatMoney(
        o.total
      )}</b></p>
      
      ${
        o.status !== "completed" && o.status !== "cancelled"
          ? `
        <div style="margin-top:16px;text-align:right">
          <button class="btn btn-warning" onclick="updSt(${o.id},'processing')">Đang xử lý</button>
          <button class="btn btn-success" onclick="updSt(${o.id},'completed')">Hoàn tất</button>
          <button class="btn btn-danger" onclick="updSt(${o.id},'cancelled')">Hủy</button>
        </div>
      `
          : ""
      }
      
      <div style="margin-top:12px;text-align:right">
        <button class="btn btn-secondary" onclick="document.getElementById('modal').classList.remove('show')">Đóng</button>
      </div>`;
    document.getElementById("modal").classList.add("show");
  } catch (e) {
    alert("Lỗi: " + e.message);
  }
}

async function updSt(id, status) {
  try {
    // Gọi API cập nhật
    await api("/orders/" + id + "/status", "PUT", { status });

    // Đóng cửa sổ modal
    document.getElementById("modal").classList.remove("show");

    // Load lại danh sách
    load();

    // Dùng alert thay vì showToast để tránh lỗi
    alert("✅ Đã cập nhật trạng thái thành công!");
  } catch (e) {
    alert("❌ Lỗi: " + e.message);
  }
}
