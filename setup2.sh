#!/bin/bash
set -e

# ============ public/login.html ============
cat > public/login.html << 'FILE_END'
<!DOCTYPE html>
<html lang="vi"><head><meta charset="UTF-8"><title>Đăng nhập - eMarket</title>
<link rel="stylesheet" href="/css/style.css">
<style>.tabs{display:flex;margin-bottom:20px;background:#f3f4f6;border-radius:8px;padding:4px}
.tabs button{flex:1;padding:10px;border:none;background:none;cursor:pointer;font-size:14px;font-weight:600;color:#666;border-radius:6px}
.tabs button.active{background:#fff;color:#1e3a8a;box-shadow:0 1px 3px rgba(0,0,0,.1)}</style></head>
<body><div class="login-wrap"><div class="login-box">
<h2>🛒 eMarket</h2>
<div class="tabs">
<button id="tc" class="active" onclick="switchTab('customer')">👤 Khách hàng</button>
<button id="ts" onclick="switchTab('staff')">🔑 Nhân viên</button>
</div>
<div><label id="lbl">Số điện thoại / Email</label><input id="u" placeholder="0901234567" autofocus></div>
<div style="margin-top:12px"><label>Mật khẩu</label><input id="p" type="password" placeholder="••••••"></div>
<div id="err" style="color:#dc2626;font-size:13px;margin-top:8px;min-height:18px"></div>
<button class="btn" onclick="doLogin()" style="width:100%;margin-top:16px;padding:12px">Đăng nhập</button>
<p id="rl" style="text-align:center;margin-top:16px;font-size:14px;color:#666">Chưa có tài khoản? <a href="/register.html" style="color:#1e3a8a;font-weight:600">Đăng ký</a></p>
<p style="text-align:center;margin-top:10px;font-size:13px"><a href="/shop.html" style="color:#888">← Xem shop</a></p>
<div style="text-align:center;margin-top:16px;font-size:11px;color:#aaa;line-height:1.6">
<div id="dc"><b>Khách:</b> 0901234567 / 123456</div>
<div id="ds" style="display:none"><b>Staff:</b> admin/admin123 · manager/manager123</div>
</div></div></div>
<script>
(function(){if(localStorage.getItem('token'))location.href='/dashboard.html';
if(localStorage.getItem('customer_token'))location.href='/shop.html';})();
let mode='customer';
function switchTab(m){mode=m;
document.getElementById('tc').classList.toggle('active',m==='customer');
document.getElementById('ts').classList.toggle('active',m==='staff');
if(m==='customer'){document.getElementById('lbl').textContent='Số điện thoại / Email';
document.getElementById('u').placeholder='0901234567';document.getElementById('rl').style.display='block';
document.getElementById('dc').style.display='block';document.getElementById('ds').style.display='none';}
else{document.getElementById('lbl').textContent='Tên đăng nhập';document.getElementById('u').placeholder='admin';
document.getElementById('rl').style.display='none';document.getElementById('dc').style.display='none';
document.getElementById('ds').style.display='block';}
document.getElementById('u').value='';document.getElementById('p').value='';document.getElementById('err').textContent='';}
async function doLogin(){const u=document.getElementById('u').value.trim();
const p=document.getElementById('p').value;const err=document.getElementById('err');err.textContent='';
if(!u||!p){err.textContent='Nhập đầy đủ';return;}
const btn=event.target;btn.disabled=true;btn.textContent='Đang...';
try{const res=await fetch('/api/auth/login',{method:'POST',headers:{'Content-Type':'application/json'},
body:JSON.stringify({username:u,password:p})});const data=await res.json();
if(!res.ok){err.textContent=data.error;btn.disabled=false;btn.textContent='Đăng nhập';return;}
if(data.user.type==='customer'){localStorage.setItem('customer_token',data.token);
localStorage.setItem('customer_user',JSON.stringify(data.user));location.href='/shop.html';}
else{localStorage.setItem('token',data.token);localStorage.setItem('user',JSON.stringify(data.user));
location.href='/dashboard.html';}}
catch(e){err.textContent='Lỗi kết nối';btn.disabled=false;btn.textContent='Đăng nhập';}}
document.getElementById('p').addEventListener('keydown',e=>{if(e.key==='Enter')doLogin();});
</script></body></html>
FILE_END

# ============ public/register.html ============
cat > public/register.html << 'FILE_END'
<!DOCTYPE html>
<html lang="vi"><head><meta charset="UTF-8"><title>Đăng ký - eMarket</title>
<link rel="stylesheet" href="/css/style.css"></head>
<body><div class="login-wrap"><div class="login-box" style="width:440px">
<h2>📝 Đăng ký khách hàng</h2>
<div><label>Họ tên *</label><input id="fn" autofocus></div>
<div style="margin-top:12px"><label>Số điện thoại *</label><input id="ph" placeholder="0901234567"></div>
<div style="margin-top:12px"><label>Email</label><input id="em" type="email"></div>
<div style="margin-top:12px"><label>Địa chỉ</label><input id="ad"></div>
<div style="margin-top:12px"><label>Mật khẩu * (≥6 ký tự)</label><input id="pw" type="password"></div>
<div style="margin-top:12px"><label>Nhập lại mật khẩu *</label><input id="pw2" type="password"></div>
<div id="err" style="color:#dc2626;font-size:13px;margin-top:8px;min-height:18px"></div>
<button class="btn" onclick="doReg()" style="width:100%;margin-top:16px;padding:12px">Đăng ký</button>
<p style="text-align:center;margin-top:16px;font-size:14px">Đã có? <a href="/login.html" style="color:#1e3a8a;font-weight:600">Đăng nhập</a></p>
</div></div>
<script>
async function doReg(){const err=document.getElementById('err');err.textContent='';
const fn=document.getElementById('fn').value.trim();const ph=document.getElementById('ph').value.trim();
const em=document.getElementById('em').value.trim();const ad=document.getElementById('ad').value.trim();
const pw=document.getElementById('pw').value;const pw2=document.getElementById('pw2').value;
if(!fn||!ph||!pw){err.textContent='Nhập đủ thông tin';return;}
if(!/^0\d{9,10}$/.test(ph.replace(/\s/g,''))){err.textContent='SĐT không hợp lệ';return;}
if(pw.length<6){err.textContent='MK ≥6 ký tự';return;}
if(pw!==pw2){err.textContent='MK không khớp';return;}
try{const res=await fetch('/api/auth/register',{method:'POST',headers:{'Content-Type':'application/json'},
body:JSON.stringify({fullname:fn,phone:ph,email:em,address:ad,password:pw})});
const data=await res.json();if(!res.ok){err.textContent=data.error;return;}
alert('Đăng ký OK! Đăng nhập ngay.');location.href='/login.html';}
catch(e){err.textContent='Lỗi kết nối';}}
</script></body></html>
FILE_END

# ============ public/dashboard.html ============
cat > public/dashboard.html << 'FILE_END'
<!DOCTYPE html>
<html lang="vi"><head><meta charset="UTF-8"><title>Tổng quan - eMarket</title>
<link rel="stylesheet" href="/css/style.css"></head>
<body><div id="nav"></div>
<div class="container"><h1>Tổng quan</h1>
<div class="stats">
<div class="stat"><div class="label">Doanh thu hôm nay</div><div class="value" id="tr">0đ</div></div>
<div class="stat"><div class="label">Đơn hôm nay</div><div class="value" id="to">0</div></div>
<div class="stat"><div class="label">Doanh thu tháng</div><div class="value" id="mr">0đ</div></div>
<div class="stat"><div class="label">Khách hàng</div><div class="value" id="cc">0</div></div>
<div class="stat"><div class="label">Sản phẩm</div><div class="value" id="pc">0</div></div>
<div class="stat"><div class="label">Tồn kho thấp</div><div class="value" id="ls" style="color:#dc2626">0</div></div>
</div>
<div class="card"><h2>Chức năng nhanh</h2>
<div style="display:grid;grid-template-columns:repeat(auto-fit,minmax(180px,1fr));gap:12px;margin-top:12px">
<a href="/orders.html" class="btn" style="text-align:center;padding:20px">📦 Xử lý đơn</a>
<a href="/inventory.html" class="btn" style="text-align:center;padding:20px">📥 Nhập hàng</a>
<a href="/reports.html" class="btn" style="text-align:center;padding:20px">📊 Báo cáo</a>
<a href="/shop.html" class="btn btn-secondary" style="text-align:center;padding:20px">🛍️ Shop</a>
</div></div>
<div class="card"><h2>Đơn gần đây</h2>
<table id="ro"><thead><tr><th>Mã</th><th>Khách</th><th class="num">Tổng</th><th>Trạng thái</th><th>Ngày</th></tr></thead><tbody></tbody></table>
</div></div>
<script src="/js/common.js"></script>
<script>
if(!requireAuth())throw 0;
document.getElementById('nav').innerHTML=renderNav('dashboard');
(async()=>{try{const s=await api('/reports/summary');
document.getElementById('tr').textContent=formatMoney(s.today.revenue);
document.getElementById('to').textContent=s.today.orders;
document.getElementById('mr').textContent=formatMoney(s.month.revenue);
document.getElementById('cc').textContent=s.customers;
document.getElementById('pc').textContent=s.products;
document.getElementById('ls').textContent=s.lowStock;
const o=await api('/orders');
document.querySelector('#ro tbody').innerHTML=o.slice(0,10).map(x=>`<tr>
<td>${x.order_code}</td><td>${x.customer_name||'Khách lẻ'}</td>
<td class="num">${formatMoney(x.total)}</td><td>${statusBadge(x.status)}</td>
<td>${formatDate(x.created_at)}</td></tr>`).join('')||'<tr><td colspan="5" style="text-align:center;color:#888">Chưa có đơn</td></tr>';
}catch(e){showToast(e.message,true);}})();
</script></body></html>
FILE_END

# ============ public/orders.html ============
cat > public/orders.html << 'FILE_END'
<!DOCTYPE html>
<html lang="vi"><head><meta charset="UTF-8"><title>Đơn hàng - eMarket</title>
<link rel="stylesheet" href="/css/style.css"></head>
<body><div id="nav"></div>
<div class="container"><h1>Quản lý đơn hàng</h1>
<div class="card">
<div class="form-row">
<div><label>Trạng thái</label><select id="fs" onchange="load()">
<option value="">Tất cả</option><option value="pending">Chờ xử lý</option>
<option value="processing">Đang xử lý</option><option value="completed">Hoàn tất</option>
<option value="cancelled">Đã hủy</option></select></div>
</div>
<table id="tbl"><thead><tr><th>Mã</th><th>Khách</th><th class="num">Tổng</th><th>Trạng thái</th><th>Ngày</th><th></th></tr></thead><tbody></tbody></table>
</div></div>
<div class="modal-backdrop" id="modal"><div class="modal"><div id="mb"></div></div></div>
<script src="/js/common.js"></script>
<script src="/js/orders.js"></script>
</body></html>
FILE_END

cat > public/js/orders.js << 'FILE_END'
if(!requireAuth())throw 0;
document.getElementById('nav').innerHTML=renderNav('orders');
async function load(){const st=document.getElementById('fs').value;
let url='/orders'+(st?'?status='+st:'');const rows=await api(url);
document.querySelector('#tbl tbody').innerHTML=rows.map(o=>`<tr>
<td><b>${o.order_code}</b></td><td>${o.customer_name||'Khách lẻ'}</td>
<td class="num">${formatMoney(o.total)}</td><td>${statusBadge(o.status)}</td>
<td>${formatDate(o.created_at)}</td>
<td><button class="btn btn-sm" onclick="viewD(${o.id})">Chi tiết</button></td></tr>`).join('')
||'<tr><td colspan="6" style="text-align:center;color:#888">Không có đơn</td></tr>';}
async function viewD(id){const o=await api('/orders/'+id);
document.getElementById('mb').innerHTML=`
<h3>Đơn ${o.order_code}</h3>
<p><b>Khách:</b> ${o.customer_name||'Khách lẻ'} ${o.customer_phone?' - '+o.customer_phone:''}</p>
<p><b>Trạng thái:</b> ${statusBadge(o.status)}</p>
${o.promo_code?`<p style="color:#16a34a"><b>Mã KM:</b> ${o.promo_code} (-${formatMoney(o.promo_discount)})</p>`:''}
<table style="margin-top:12px"><thead><tr><th>SP</th><th class="num">SL</th><th class="num">Đơn giá</th><th class="num">T.Tiền</th></tr></thead>
<tbody>${o.items.map(it=>`<tr><td>${it.product_name}</td><td class="num">${it.quantity}</td>
<td class="num">${formatMoney(it.unit_price)}</td><td class="num">${formatMoney(it.total_price)}</td></tr>`).join('')}</tbody></table>
<p style="text-align:right;margin-top:12px;font-size:18px"><b>Tổng: ${formatMoney(o.total)}</b></p>
${o.status!=='completed'&&o.status!=='cancelled'?`
<div style="margin-top:16px;text-align:right">
<button class="btn btn-warning" onclick="updSt(${o.id},'processing')">Đang xử lý</button>
<button class="btn btn-success" onclick="updSt(${o.id},'completed')">Hoàn tất</button>
<button class="btn btn-danger" onclick="updSt(${o.id},'cancelled')">Hủy</button></div>`:''}
<div style="margin-top:12px;text-align:right">
<button class="btn btn-secondary" onclick="document.getElementById('modal').classList.remove('show')">Đóng</button></div>`;
document.getElementById('modal').classList.add('show');}
async function updSt(id,status){try{await api('/orders/'+id+'/status','PUT',{status});
document.getElementById('modal').classList.remove('show');load();showToast('Đã cập nhật');}
catch(e){showToast(e.message,true);}}
load();
FILE_END

# ============ public/products.html ============
cat > public/products.html << 'FILE_END'
<!DOCTYPE html>
<html lang="vi"><head><meta charset="UTF-8"><title>Hàng hóa - eMarket</title>
<link rel="stylesheet" href="/css/style.css"></head>
<body><div id="nav"></div>
<div class="container"><h1>Quản lý hàng hóa</h1>
<div class="card">
<div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:12px;gap:8px;flex-wrap:wrap">
<input id="search" placeholder="Tìm theo tên/mã vạch..." style="max-width:300px" oninput="render()">
<div style="display:flex;gap:8px">
<button class="btn btn-success" onclick="exportCSV()">📥 Xuất Excel</button>
<button class="btn btn-secondary" onclick="document.getElementById('fi').click()">📂 Nhập Excel</button>
<input type="file" id="fi" accept=".csv" style="display:none" onchange="importCSV(this)">
<button class="btn" onclick="openForm()">+ Thêm hàng</button>
</div></div>
<table id="tbl"><thead><tr>
<th>Mã vạch</th><th>Tên</th><th>Loại</th><th>Nhà CC</th>
<th class="num">Giá nhập</th><th class="num">Giá bán</th><th class="num">Giảm</th><th>HOT</th><th>Hạn dùng</th><th></th>
</tr></thead><tbody></tbody></table></div></div>
<div class="modal-backdrop" id="modal"><div class="modal">
<h3 id="mt">Thêm hàng hóa</h3><input type="hidden" id="pid">
<div class="form-row">
<div><label>Mã vạch</label><input id="fb"></div>
<div><label>Tên</label><input id="fnm"></div></div>
<div class="form-row">
<div><label>Loại hàng</label><select id="fc"></select></div>
<div><label>Nhà CC</label><select id="fs"></select></div></div>
<div class="form-row">
<div><label>Đơn vị</label><input id="fu" value="cái"></div>
<div><label>Giá nhập</label><input id="fcost" type="number" value="0"></div>
<div><label>Giá bán</label><input id="fsell" type="number" value="0"></div></div>
<div class="form-row">
<div><label>VAT (%)</label><input id="fv" type="number" value="0"></div>
<div><label>Hạn dùng</label><input id="fe" type="date"></div>
<div><label>Min</label><input id="fmin" type="number" value="5"></div>
<div><label>Max</label><input id="fmax" type="number" value="1000"></div></div>
<div class="form-row" style="background:#fff8e7;padding:12px;border-radius:6px">
<div><label>🔥 Giảm giá (%)</label><input id="fd" type="number" value="0" min="0" max="100"></div>
<div style="display:flex;align-items:center;padding-top:22px">
<label style="display:flex;align-items:center;gap:8px;cursor:pointer">
<input type="checkbox" id="fhot" style="width:auto;margin:0"><span>⭐ Đánh dấu HOT</span></label></div></div>
<div style="text-align:right;margin-top:16px">
<button class="btn btn-secondary" onclick="closeForm()">Hủy</button>
<button class="btn" onclick="saveP()">Lưu</button></div>
</div></div>
<script src="/js/common.js"></script><script src="/js/products.js"></script>
</body></html>
FILE_END

cat > public/js/products.js << 'FILE_END'
if(!requireAuth())throw 0;
document.getElementById('nav').innerHTML=renderNav('products');
let AP=[],CATs=[],SUPs=[];
async function load(){[AP,CATs,SUPs]=await Promise.all([api('/products'),api('/categories'),api('/suppliers')]);
document.getElementById('fc').innerHTML='<option value="">--</option>'+CATs.map(c=>`<option value="${c.id}">${c.name}</option>`).join('');
document.getElementById('fs').innerHTML='<option value="">--</option>'+SUPs.map(s=>`<option value="${s.id}">${s.name}</option>`).join('');
render();}
function render(){const q=document.getElementById('search').value.toLowerCase();
const rows=AP.filter(p=>!q||p.name.toLowerCase().includes(q)||p.barcode.includes(q));
document.querySelector('#tbl tbody').innerHTML=rows.map(p=>{
const fp=p.discount_percent>0?Math.round(p.sell_price*(100-p.discount_percent)/100):p.sell_price;
return `<tr>
<td style="font-family:monospace;font-size:12px">${p.barcode}</td>
<td>${p.name}${p.is_hot?' 🔥':''}</td><td>${p.category_name||''}</td><td>${p.supplier_name||''}</td>
<td class="num">${formatMoney(p.cost_price)}</td>
<td class="num">${p.discount_percent>0?`<b style="color:#ee4d2d">${formatMoney(fp)}</b><br><small style="color:#999;text-decoration:line-through">${formatMoney(p.sell_price)}</small>`:formatMoney(p.sell_price)}</td>
<td class="num">${p.discount_percent>0?`<span class="badge badge-pending">-${p.discount_percent}%</span>`:'—'}</td>
<td>${p.is_hot?'<span class="badge badge-cancelled">HOT</span>':'—'}</td>
<td>${p.expiry_date||''}</td>
<td style="white-space:nowrap"><button class="btn btn-sm" onclick='openForm(${JSON.stringify(p).replace(/'/g,"&#39;")})'>Sửa</button>
<button class="btn btn-sm btn-danger" onclick="delP(${p.id})">Xóa</button></td></tr>`;}).join('')
||'<tr><td colspan="10" style="text-align:center;color:#888">Không có dữ liệu</td></tr>';}
function openForm(p){document.getElementById('mt').textContent=p?'Sửa':'Thêm';
document.getElementById('pid').value=p?p.id:'';
document.getElementById('fb').value=p?p.barcode:'';
document.getElementById('fnm').value=p?p.name:'';
document.getElementById('fc').value=p?(p.category_id||''):'';
document.getElementById('fs').value=p?(p.supplier_id||''):'';
document.getElementById('fu').value=p?p.unit:'cái';
document.getElementById('fcost').value=p?p.cost_price:0;
document.getElementById('fsell').value=p?p.sell_price:0;
document.getElementById('fv').value=p?p.vat:0;
document.getElementById('fe').value=p&&p.expiry_date?p.expiry_date:'';
document.getElementById('fmin').value=p?p.min_stock:5;
document.getElementById('fmax').value=p?p.max_stock:1000;
document.getElementById('fd').value=p?(p.discount_percent||0):0;
document.getElementById('fhot').checked=p?!!p.is_hot:false;
document.getElementById('modal').classList.add('show');}
function closeForm(){document.getElementById('modal').classList.remove('show');}
async function saveP(){const id=document.getElementById('pid').value;
const body={barcode:document.getElementById('fb').value,name:document.getElementById('fnm').value,
category_id:document.getElementById('fc').value||null,supplier_id:document.getElementById('fs').value||null,
unit:document.getElementById('fu').value,cost_price:Number(document.getElementById('fcost').value),
sell_price:Number(document.getElementById('fsell').value),vat:Number(document.getElementById('fv').value),
expiry_date:document.getElementById('fe').value||null,
min_stock:Number(document.getElementById('fmin').value),max_stock:Number(document.getElementById('fmax').value),
discount_percent:Number(document.getElementById('fd').value)||0,
is_hot:document.getElementById('fhot').checked?1:0};
try{if(id)await api('/products/'+id,'PUT',body);else await api('/products','POST',body);
closeForm();load();showToast('Đã lưu');}catch(e){showToast(e.message,true);}}
async function delP(id){if(!confirm('Xóa?'))return;
try{await api('/products/'+id,'DELETE');load();showToast('Đã xóa');}catch(e){showToast(e.message,true);}}
async function exportCSV(){const res=await fetch(API+'/products/export.csv',{headers:getAuthHeaders()});
const blob=await res.blob();const url=URL.createObjectURL(blob);
const a=document.createElement('a');a.href=url;a.download='products.csv';a.click();URL.revokeObjectURL(url);}
async function importCSV(input){const f=input.files[0];if(!f)return;
const text=await f.text();const rows=parseCSV(text);
try{const res=await api('/products/import','POST',{rows});showToast(res.message);load();}
catch(e){showToast(e.message,true);}input.value='';}
load();
FILE_END

# ============ public/customers.html ============
cat > public/customers.html << 'FILE_END'
<!DOCTYPE html>
<html lang="vi"><head><meta charset="UTF-8"><title>Khách hàng - eMarket</title>
<link rel="stylesheet" href="/css/style.css"></head>
<body><div id="nav"></div>
<div class="container"><h1>Quản lý khách hàng</h1>
<div class="card">
<div style="display:flex;justify-content:space-between;margin-bottom:12px;gap:8px;flex-wrap:wrap">
<input id="search" placeholder="Tìm tên/SĐT..." style="max-width:300px" oninput="render()">
<div style="display:flex;gap:8px">
<button class="btn btn-success" onclick="exportCSV()">📥 Xuất Excel</button>
<button class="btn" onclick="openForm()">+ Thêm KH</button></div></div>
<table id="tbl"><thead><tr>
<th>Mã</th><th>Tên</th><th>SĐT</th><th>Loại</th><th>Thẻ</th>
<th class="num">Điểm</th><th class="num">Tổng chi</th><th></th></tr></thead><tbody></tbody></table>
</div></div>
<div class="modal-backdrop" id="modal"><div class="modal"><div id="mb"></div></div></div>
<script src="/js/common.js"></script><script src="/js/customers.js"></script>
</body></html>
FILE_END

cat > public/js/customers.js << 'FILE_END'
if(!requireAuth())throw 0;
document.getElementById('nav').innerHTML=renderNav('customers');
let A=[],T=[];
async function load(){[A,T]=await Promise.all([api('/customers'),api('/customers/types')]);render();}
function render(){const q=document.getElementById('search').value.toLowerCase();
const rows=A.filter(c=>!q||c.fullname.toLowerCase().includes(q)||(c.phone||'').includes(q));
document.querySelector('#tbl tbody').innerHTML=rows.map(c=>`<tr>
<td>${c.code}</td><td>${c.fullname}</td><td>${c.phone||''}</td>
<td>${c.type_name||''}${c.discount_percent?` (${c.discount_percent}%)`:''}</td>
<td>${c.loyalty_card||'-'}</td><td class="num">${c.loyalty_points}</td>
<td class="num">${formatMoney(c.total_spent)}</td>
<td style="white-space:nowrap"><button class="btn btn-sm" onclick='openForm(${JSON.stringify(c).replace(/'/g,"&#39;")})'>Sửa</button>
<button class="btn btn-sm btn-warning" onclick="viewOrd(${c.id})">Lịch sử</button>
<button class="btn btn-sm btn-secondary" onclick="openPrice(${c.id})">Giá riêng</button></td></tr>`).join('')
||'<tr><td colspan="8" style="text-align:center;color:#888">Không có</td></tr>';}
function closeModal(){document.getElementById('modal').classList.remove('show');}
function openForm(c){document.getElementById('mb').innerHTML=`
<h3>${c?'Sửa':'Thêm'} khách hàng</h3><input type="hidden" id="cid" value="${c?c.id:''}">
<div class="form-row"><div><label>Họ tên *</label><input id="ffn" value="${c?c.fullname:''}"></div>
<div><label>SĐT</label><input id="fph" value="${c?(c.phone||''):''}"></div></div>
<div class="form-row"><div><label>Email</label><input id="fem" value="${c?(c.email||''):''}"></div>
<div><label>Địa chỉ</label><input id="fad" value="${c?(c.address||''):''}"></div></div>
<div class="form-row"><div><label>Loại</label>
<select id="fty">${T.map(t=>`<option value="${t.id}" ${c&&c.customer_type_id===t.id?'selected':''}>${t.name} (${t.discount_percent}%)</option>`).join('')}</select></div>
<div><label>Thẻ TT</label><input id="flo" value="${c?(c.loyalty_card||''):''}"></div></div>
<div style="text-align:right;margin-top:16px">
<button class="btn btn-secondary" onclick="closeModal()">Hủy</button>
<button class="btn" onclick="saveC()">Lưu</button></div>`;
document.getElementById('modal').classList.add('show');}
async function saveC(){const id=document.getElementById('cid').value;
const body={fullname:document.getElementById('ffn').value,phone:document.getElementById('fph').value,
email:document.getElementById('fem').value,address:document.getElementById('fad').value,
customer_type_id:Number(document.getElementById('fty').value),
loyalty_card:document.getElementById('flo').value||null};
try{if(id)await api('/customers/'+id,'PUT',body);else await api('/customers','POST',body);
closeModal();load();showToast('Đã lưu');}catch(e){showToast(e.message,true);}}
async function viewOrd(id){const o=await api('/customers/'+id+'/orders');
document.getElementById('mb').innerHTML=`<h3>Lịch sử đơn</h3>
${o.length?`<table style="margin-top:12px"><thead><tr><th>Mã</th><th>Loại</th><th class="num">Tổng</th><th>Trạng thái</th><th>Ngày</th></tr></thead>
<tbody>${o.map(x=>`<tr><td>${x.order_code}</td><td>${x.order_type==='online'?'Online':'POS'}</td>
<td class="num">${formatMoney(x.total)}</td><td>${statusBadge(x.status)}</td>
<td>${formatDate(x.created_at)}</td></tr>`).join('')}</tbody></table>`:'<p style="color:#888;margin-top:12px">Chưa có đơn</p>'}
<div style="text-align:right;margin-top:16px"><button class="btn btn-secondary" onclick="closeModal()">Đóng</button></div>`;
document.getElementById('modal').classList.add('show');}
async function openPrice(id){const [P,C]=await Promise.all([api('/products'),api('/customers/'+id+'/prices')]);
const map={};C.forEach(x=>map[x.product_id]=x.price);
document.getElementById('mb').innerHTML=`<h3>Giá riêng</h3>
<p style="font-size:13px;color:#666;margin-bottom:12px">Để trống = giá mặc định</p>
<div style="max-height:400px;overflow-y:auto">${P.slice(0,100).map(p=>`
<div style="display:flex;gap:8px;align-items:center;margin-bottom:6px">
<span style="flex:1;font-size:13px">${p.name} <small style="color:#888">(${formatMoney(p.sell_price)})</small></span>
<input type="number" data-pid="${p.id}" value="${map[p.id]||''}" placeholder="${p.sell_price}" style="width:130px"></div>`).join('')}</div>
<div style="text-align:right;margin-top:16px">
<button class="btn btn-secondary" onclick="closeModal()">Hủy</button>
<button class="btn" onclick="savePr(${id})">Lưu</button></div>`;
document.getElementById('modal').classList.add('show');}
async function savePr(cid){const ins=document.querySelectorAll('#mb input[data-pid]');
for(const inp of ins){const pid=Number(inp.dataset.pid);const v=inp.value;
if(v)await api('/customers/'+cid+'/price','POST',{product_id:pid,price:Number(v)});
else{try{await api('/customers/'+cid+'/price/'+pid,'DELETE');}catch{}}}
closeModal();showToast('Đã lưu');}
async function exportCSV(){const res=await fetch(API+'/customers/export.csv',{headers:getAuthHeaders()});
const blob=await res.blob();const url=URL.createObjectURL(blob);
const a=document.createElement('a');a.href=url;a.download='customers.csv';a.click();URL.revokeObjectURL(url);}
load();
FILE_END

# ============ public/inventory.html ============
cat > public/inventory.html << 'FILE_END'
<!DOCTYPE html>
<html lang="vi"><head><meta charset="UTF-8"><title>Nhập hàng - Tồn kho</title>
<link rel="stylesheet" href="/css/style.css"></head>
<body><div id="nav"></div>
<div class="container"><h1>Nhập hàng - Tồn kho</h1>
<div class="stats">
<div class="stat"><div class="label">Cảnh báo tồn</div><div class="value" id="ac">0</div></div>
<div class="stat"><div class="label">Mặt hàng</div><div class="value" id="pc">0</div></div>
</div>
<div class="card">
<div style="display:flex;gap:12px;margin-bottom:12px;flex-wrap:wrap">
<button class="btn" onclick="openImp()">+ Lập phiếu nhập</button>
<button class="btn btn-warning" onclick="showAlerts()">Xem cảnh báo</button>
<button class="btn btn-secondary" onclick="load()">Xem tất cả</button></div>
<table id="tbl"><thead><tr>
<th>Sản phẩm</th><th>Kho</th><th class="num">Tồn</th><th class="num">Min</th><th class="num">Max</th><th>Cảnh báo</th>
</tr></thead><tbody></tbody></table></div></div>
<div class="modal-backdrop" id="modal"><div class="modal"><div id="mb"></div></div></div>
<script src="/js/common.js"></script><script src="/js/inventory.js"></script>
</body></html>
FILE_END

cat > public/js/inventory.js << 'FILE_END'
if(!requireAuth())throw 0;
document.getElementById('nav').innerHTML=renderNav('inventory');
let AI=[];
async function load(){AI=await api('/inventory');
document.getElementById('pc').textContent=new Set(AI.map(i=>i.product_id)).size;
const al=AI.filter(i=>i.quantity<i.min_stock||i.quantity>i.max_stock);
document.getElementById('ac').textContent=al.length;render(AI);}
function render(rows){document.querySelector('#tbl tbody').innerHTML=rows.map(i=>{
let a='ok',lb='Bình thường';
if(i.quantity<i.min_stock){a='low';lb='Dưới min';}
else if(i.quantity>i.max_stock){a='high';lb='Vượt max';}
return `<tr><td>${i.product_name}</td><td>${i.warehouse_name}</td>
<td class="num">${i.quantity}</td><td class="num">${i.min_stock}</td><td class="num">${i.max_stock}</td>
<td><span class="badge badge-${a}">${lb}</span></td></tr>`;}).join('')
||'<tr><td colspan="6" style="text-align:center;color:#888">Không có dữ liệu</td></tr>';}
function showAlerts(){render(AI.filter(i=>i.quantity<i.min_stock||i.quantity>i.max_stock));}
async function openImp(){const [P,W]=await Promise.all([api('/products'),api('/inventory/warehouses')]);
document.getElementById('mb').innerHTML=`<h3>Lập phiếu nhập</h3>
<div class="form-row"><div><label>Kho</label><select id="iwh">${W.map(w=>`<option value="${w.id}">${w.name}</option>`).join('')}</select></div></div>
<div style="max-height:400px;overflow-y:auto;margin-top:12px">
<table><thead><tr><th>Sản phẩm</th><th class="num">SL</th><th class="num">Đơn giá</th></tr></thead>
<tbody>${P.slice(0,30).map(p=>`<tr><td>${p.name}</td>
<td><input type="number" min="0" value="0" data-pid="${p.id}" data-f="q" style="width:80px"></td>
<td><input type="number" min="0" value="${p.cost_price}" data-pid="${p.id}" data-f="c" style="width:110px"></td></tr>`).join('')}</tbody></table></div>
<div style="text-align:right;margin-top:16px">
<button class="btn btn-secondary" onclick="document.getElementById('modal').classList.remove('show')">Hủy</button>
<button class="btn btn-success" onclick="doImp()">Nhập</button></div>`;
document.getElementById('modal').classList.add('show');}
async function doImp(){const wh=Number(document.getElementById('iwh').value);
const qs=document.querySelectorAll('#mb input[data-f="q"]');
const cs=document.querySelectorAll('#mb input[data-f="c"]');
const items=[];qs.forEach((q,i)=>{const n=Number(q.value);if(n>0)items.push({product_id:Number(q.dataset.pid),quantity:n,unit_cost:Number(cs[i].value)||0});});
if(!items.length)return showToast('Chưa nhập SL',true);
try{await api('/inventory/import','POST',{warehouse_id:wh,items,note:''});
document.getElementById('modal').classList.remove('show');load();showToast('Nhập thành công');}
catch(e){showToast(e.message,true);}}
load();
FILE_END

# ============ public/catalog.html ============
cat > public/catalog.html << 'FILE_END'
<!DOCTYPE html>
<html lang="vi"><head><meta charset="UTF-8"><title>Danh mục - eMarket</title>
<link rel="stylesheet" href="/css/style.css">
<style>.tb{background:none;border:none;padding:10px 16px;cursor:pointer;color:#666;border-bottom:3px solid transparent;font-size:14px}
.tb.active{color:#1e3a8a;border-bottom-color:#1e3a8a;font-weight:600}</style></head>
<body><div id="nav"></div>
<div class="container"><h1>Quản lý danh mục</h1>
<div class="card">
<div style="display:flex;gap:4px;border-bottom:1px solid #e5e7eb;margin-bottom:16px">
<button class="tb active" data-tab="categories" onclick="sw('categories')">Loại</button>
<button class="tb" data-tab="suppliers" onclick="sw('suppliers')">NCC</button>
<button class="tb" data-tab="warehouses" onclick="sw('warehouses')">Kho</button>
<button class="tb" data-tab="customer-types" onclick="sw('customer-types')">Loại KH</button></div>
<div style="display:flex;justify-content:flex-end;margin-bottom:12px">
<button class="btn" onclick="openF()">+ Thêm</button></div>
<table id="tbl"><thead><tr id="th"></tr></thead><tbody></tbody></table></div></div>
<div class="modal-backdrop" id="modal"><div class="modal">
<h3 id="mt"></h3><div id="mb"></div>
<div style="text-align:right;margin-top:16px">
<button class="btn btn-secondary" onclick="document.getElementById('modal').classList.remove('show')">Hủy</button>
<button class="btn" onclick="save()">Lưu</button></div></div></div>
<script src="/js/common.js"></script><script src="/js/catalog.js"></script>
</body></html>
FILE_END

cat > public/js/catalog.js << 'FILE_END'
if(!requireAuth())throw 0;
document.getElementById('nav').innerHTML=renderNav('catalog');
let tab='categories',IT=[];
const CFG={
categories:{title:'Loại hàng',head:['Tên','Mô tả',''],
fields:[{k:'name',l:'Tên *'},{k:'description',l:'Mô tả'}],
render:r=>[r.name,r.description||'-',btns(r)]},
suppliers:{title:'NCC',head:['Tên','SĐT','Địa chỉ','Email',''],
fields:[{k:'name',l:'Tên *'},{k:'phone',l:'SĐT'},{k:'address',l:'Địa chỉ'},{k:'email',l:'Email'}],
render:r=>[r.name,r.phone||'-',r.address||'-',r.email||'-',btns(r)]},
warehouses:{title:'Kho',head:['Tên','Địa chỉ',''],
fields:[{k:'name',l:'Tên *'},{k:'address',l:'Địa chỉ'}],
render:r=>[r.name,r.address||'-',btns(r)]},
'customer-types':{title:'Loại KH',head:['Tên','Giảm (%)',''],
fields:[{k:'name',l:'Tên *'},{k:'discount_percent',l:'Giảm (%)',t:'number',d:0}],
render:r=>[r.name,r.discount_percent+'%',btns(r)]}};
function btns(r){return `<button class="btn btn-sm" onclick='openF(${JSON.stringify(r).replace(/'/g,"&#39;")})'>Sửa</button>
<button class="btn btn-sm btn-danger" onclick="del(${r.id})">Xóa</button>`;}
async function load(){IT=await api('/'+tab);render();}
function render(){const c=CFG[tab];
document.getElementById('th').innerHTML=c.head.map(h=>`<th>${h}</th>`).join('');
document.querySelector('#tbl tbody').innerHTML=IT.map(r=>`<tr>${c.render(r).map(x=>`<td>${x}</td>`).join('')}</tr>`).join('')
||'<tr><td colspan="99" style="text-align:center;color:#888">Chưa có</td></tr>';}
function sw(t){tab=t;document.querySelectorAll('.tb').forEach(b=>b.classList.toggle('active',b.dataset.tab===t));load();}
function openF(r){const c=CFG[tab];document.getElementById('mt').textContent=(r?'Sửa ':'Thêm ')+c.title;
document.getElementById('mb').innerHTML=c.fields.map(f=>`<div style="margin-bottom:12px">
<label>${f.l}</label><input id="fd_${f.k}" type="${f.t||'text'}" value="${r?(r[f.k]??''):(f.d??'')}"></div>`).join('')
+(r?`<input type="hidden" id="eid" value="${r.id}">`:'');
document.getElementById('modal').classList.add('show');}
async function save(){const c=CFG[tab];const body={};
for(const f of c.fields){body[f.k]=document.getElementById('fd_'+f.k).value;
if(f.t==='number')body[f.k]=Number(body[f.k])||0;}
const eid=document.getElementById('eid');
try{if(eid)await api('/'+tab+'/'+eid.value,'PUT',body);else await api('/'+tab,'POST',body);
document.getElementById('modal').classList.remove('show');load();showToast('Đã lưu');}
catch(e){showToast(e.message,true);}}
async function del(id){if(!confirm('Xóa?'))return;
try{await api('/'+tab+'/'+id,'DELETE');load();showToast('Đã xóa');}catch(e){showToast(e.message,true);}}
load();
FILE_END

# ============ public/promotions.html ============
cat > public/promotions.html << 'FILE_END'
<!DOCTYPE html>
<html lang="vi"><head><meta charset="UTF-8"><title>Mã khuyến mãi</title>
<link rel="stylesheet" href="/css/style.css"></head>
<body><div id="nav"></div>
<div class="container"><h1>Mã khuyến mãi</h1>
<div class="card">
<div style="display:flex;justify-content:flex-end;margin-bottom:12px">
<button class="btn" onclick="openF()">+ Thêm mã</button></div>
<table id="tbl"><thead><tr>
<th>Mã</th><th>Mô tả</th><th>Giảm</th><th class="num">Đơn min</th>
<th>Hiệu lực</th><th class="num">Dùng</th><th>Trạng thái</th><th></th>
</tr></thead><tbody></tbody></table></div></div>
<div class="modal-backdrop" id="modal"><div class="modal">
<h3 id="mt">Thêm mã</h3><input type="hidden" id="pid">
<div class="form-row"><div><label>Mã *</label><input id="fc" style="text-transform:uppercase"></div>
<div><label>Mô tả</label><input id="fd"></div></div>
<div class="form-row"><div><label>Loại</label>
<select id="ft"><option value="percent">%</option><option value="fixed">VNĐ</option></select></div>
<div><label>Giá trị *</label><input id="fv" type="number" value="10"></div>
<div><label>Max (VNĐ)</label><input id="fm" type="number"></div></div>
<div class="form-row"><div><label>Đơn min</label><input id="fmin" type="number" value="0"></div>
<div><label>Giới hạn lượt</label><input id="fl" type="number"></div></div>
<div class="form-row"><div><label>Từ ngày</label><input id="ff" type="date"></div>
<div><label>Đến ngày</label><input id="fto" type="date"></div></div>
<div id="arow" style="display:none;margin-bottom:12px">
<label><input type="checkbox" id="fa" checked style="width:auto"> Hoạt động</label></div>
<div style="text-align:right;margin-top:16px">
<button class="btn btn-secondary" onclick="document.getElementById('modal').classList.remove('show')">Hủy</button>
<button class="btn" onclick="save()">Lưu</button></div></div></div>
<script src="/js/common.js"></script><script src="/js/promotions.js"></script>
</body></html>
FILE_END

cat > public/js/promotions.js << 'FILE_END'
if(!requireAuth())throw 0;
document.getElementById('nav').innerHTML=renderNav('promotions');
let P=[];
async function load(){P=await api('/promotions');render();}
function render(){const t=new Date().toISOString().slice(0,10);
document.querySelector('#tbl tbody').innerHTML=P.map(p=>{
let st='<span class="badge badge-completed">Chạy</span>';
if(!p.active)st='<span class="badge badge-cancelled">Khóa</span>';
else if(p.start_date&&p.start_date>t)st='<span class="badge badge-pending">Chưa bắt đầu</span>';
else if(p.end_date&&p.end_date<t)st='<span class="badge badge-cancelled">Hết hạn</span>';
else if(p.usage_limit&&p.used_count>=p.usage_limit)st='<span class="badge badge-cancelled">Hết lượt</span>';
const d=p.discount_type==='percent'?`${p.discount_value}%${p.max_discount?` (max ${formatMoney(p.max_discount)})`:''}`:formatMoney(p.discount_value);
return `<tr><td><b style="font-family:monospace;color:#ee4d2d">${p.code}</b></td>
<td>${p.description||'-'}</td><td>${d}</td><td class="num">${formatMoney(p.min_order_value)}</td>
<td style="font-size:12px">${p.start_date||'—'} → ${p.end_date||'∞'}</td>
<td class="num">${p.used_count}${p.usage_limit?' / '+p.usage_limit:''}</td>
<td>${st}</td>
<td><button class="btn btn-sm" onclick='openF(${JSON.stringify(p).replace(/'/g,"&#39;")})'>Sửa</button>
<button class="btn btn-sm btn-danger" onclick="del(${p.id})">Xóa</button></td></tr>`;}).join('')
||'<tr><td colspan="8" style="text-align:center;color:#888">Chưa có mã</td></tr>';}
function openF(p){document.getElementById('mt').textContent=p?'Sửa':'Thêm';
document.getElementById('pid').value=p?p.id:'';
document.getElementById('fc').value=p?p.code:'';
document.getElementById('fd').value=p?(p.description||''):'';
document.getElementById('ft').value=p?p.discount_type:'percent';
document.getElementById('fv').value=p?p.discount_value:10;
document.getElementById('fm').value=p&&p.max_discount?p.max_discount:'';
document.getElementById('fmin').value=p?p.min_order_value:0;
document.getElementById('fl').value=p&&p.usage_limit?p.usage_limit:'';
document.getElementById('ff').value=p&&p.start_date?p.start_date:'';
document.getElementById('fto').value=p&&p.end_date?p.end_date:'';
document.getElementById('arow').style.display=p?'block':'none';
document.getElementById('fa').checked=p?!!p.active:true;
document.getElementById('modal').classList.add('show');}
async function save(){const id=document.getElementById('pid').value;
const body={code:document.getElementById('fc').value,description:document.getElementById('fd').value,
discount_type:document.getElementById('ft').value,discount_value:Number(document.getElementById('fv').value),
max_discount:document.getElementById('fm').value?Number(document.getElementById('fm').value):null,
min_order_value:Number(document.getElementById('fmin').value)||0,
usage_limit:document.getElementById('fl').value?Number(document.getElementById('fl').value):null,
start_date:document.getElementById('ff').value||null,end_date:document.getElementById('fto').value||null,
active:id?Number(document.getElementById('fa').checked):1};
try{if(id)await api('/promotions/'+id,'PUT',body);else await api('/promotions','POST',body);
document.getElementById('modal').classList.remove('show');load();showToast('Đã lưu');}
catch(e){showToast(e.message,true);}}
async function del(id){if(!confirm('Xóa?'))return;
try{await api('/promotions/'+id,'DELETE');load();showToast('Đã xóa');}catch(e){showToast(e.message,true);}}
load();
FILE_END

# ============ public/reports.html ============
cat > public/reports.html << 'FILE_END'
<!DOCTYPE html>
<html lang="vi"><head><meta charset="UTF-8"><title>Báo cáo - eMarket</title>
<link rel="stylesheet" href="/css/style.css"></head>
<body><div id="nav"></div>
<div class="container"><h1>Báo cáo thống kê</h1>
<div class="stats">
<div class="stat"><div class="label">Doanh thu hôm nay</div><div class="value" id="tr">0đ</div></div>
<div class="stat"><div class="label">Đơn hôm nay</div><div class="value" id="to">0</div></div>
<div class="stat"><div class="label">Doanh thu tháng</div><div class="value" id="mr">0đ</div></div>
<div class="stat"><div class="label">Khách</div><div class="value" id="cc">0</div></div>
</div>
<div class="card"><div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:12px">
<h2>Doanh thu theo ngày</h2><div class="no-print">
<button class="btn btn-sm btn-secondary" onclick="window.print()">🖨️ In</button>
<button class="btn btn-sm btn-success" onclick="expRev()">📥 Excel</button></div></div>
<div class="form-row no-print"><div><label>Từ</label><input type="date" id="from"></div>
<div><label>Đến</label><input type="date" id="to2"></div>
<div style="display:flex;align-items:flex-end"><button class="btn" onclick="loadRev()">Xem</button></div></div>
<table id="tbr"><thead><tr><th>Ngày</th><th class="num">Số đơn</th><th class="num">Doanh thu</th></tr></thead><tbody></tbody></table></div>
<div class="card"><div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:12px">
<h2>Top sản phẩm</h2><div class="no-print">
<button class="btn btn-sm btn-secondary" onclick="window.print()">🖨️ In</button>
<button class="btn btn-sm btn-success" onclick="expTop()">📥 Excel</button></div></div>
<table id="tbt"><thead><tr><th>SP</th><th class="num">SL</th><th class="num">Doanh thu</th></tr></thead><tbody></tbody></table></div>
<div class="card"><div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:12px">
<h2>Doanh thu theo NCC</h2><div class="no-print">
<button class="btn btn-sm btn-secondary" onclick="window.print()">🖨️ In</button>
<button class="btn btn-sm btn-success" onclick="expSup()">📥 Excel</button></div></div>
<table id="tbs"><thead><tr><th>NCC</th><th class="num">SL</th><th class="num">Doanh thu</th></tr></thead><tbody></tbody></table></div>
</div>
<script src="/js/common.js"></script><script src="/js/reports.js"></script>
</body></html>
FILE_END

cat > public/js/reports.js << 'FILE_END'
if(!requireAuth())throw 0;
document.getElementById('nav').innerHTML=renderNav('reports');
let RR=[],TR=[],SR=[];
async function sum(){const s=await api('/reports/summary');
document.getElementById('tr').textContent=formatMoney(s.today.revenue);
document.getElementById('to').textContent=s.today.orders;
document.getElementById('mr').textContent=formatMoney(s.month.revenue);
document.getElementById('cc').textContent=s.customers;}
async function loadRev(){const f=document.getElementById('from').value;const t=document.getElementById('to2').value;
let u='/reports/revenue?';if(f)u+='from='+f+'&';if(t)u+='to='+t;
RR=await api(u);document.querySelector('#tbr tbody').innerHTML=RR.map(r=>`<tr>
<td>${r.day}</td><td class="num">${r.orders}</td><td class="num">${formatMoney(r.revenue)}</td></tr>`).join('')
||'<tr><td colspan="3" style="text-align:center;color:#888">Không có</td></tr>';}
async function loadTop(){TR=await api('/reports/top-products');
document.querySelector('#tbt tbody').innerHTML=TR.map(r=>`<tr>
<td>${r.product_name}</td><td class="num">${r.qty}</td><td class="num">${formatMoney(r.revenue)}</td></tr>`).join('')
||'<tr><td colspan="3" style="text-align:center;color:#888">Không có</td></tr>';}
async function loadSup(){SR=await api('/reports/by-supplier');
document.querySelector('#tbs tbody').innerHTML=SR.map(r=>`<tr>
<td>${r.supplier_name||'(Không rõ)'}</td><td class="num">${r.qty}</td><td class="num">${formatMoney(r.revenue)}</td></tr>`).join('')
||'<tr><td colspan="3" style="text-align:center;color:#888">Không có</td></tr>';}
function expRev(){downloadCSV('doanh-thu.csv',RR,[{label:'Ngày',value:'day'},{label:'Số đơn',value:'orders'},{label:'Doanh thu',value:'revenue'}]);}
function expTop(){downloadCSV('top.csv',TR,[{label:'SP',value:'product_name'},{label:'SL',value:'qty'},{label:'Doanh thu',value:'revenue'}]);}
function expSup(){downloadCSV('ncc.csv',SR,[{label:'NCC',value:r=>r.supplier_name||'(Không rõ)'},{label:'SL',value:'qty'},{label:'Doanh thu',value:'revenue'}]);}
sum();loadRev();loadTop();loadSup();
FILE_END

# ============ public/users.html ============
cat > public/users.html << 'FILE_END'
<!DOCTYPE html>
<html lang="vi"><head><meta charset="UTF-8"><title>Người dùng - eMarket</title>
<link rel="stylesheet" href="/css/style.css"></head>
<body><div id="nav"></div>
<div class="container"><h1>Quản lý người dùng</h1>
<div class="card">
<div style="display:flex;justify-content:flex-end;margin-bottom:12px">
<button class="btn" onclick="openF()">+ Thêm người dùng</button></div>
<table id="tbl"><thead><tr>
<th>Username</th><th>Họ tên</th><th>Vai trò</th><th>Trạng thái</th><th></th>
</tr></thead><tbody></tbody></table></div></div>
<div class="modal-backdrop" id="modal"><div class="modal"><div id="mb"></div></div></div>
<script src="/js/common.js"></script><script src="/js/users.js"></script>
</body></html>
FILE_END

cat > public/js/users.js << 'FILE_END'
if(!requireAuth())throw 0;
document.getElementById('nav').innerHTML=renderNav('users');
const R={admin:'Quản trị',manager:'Quản lý',cashier:'Thu ngân',warehouse:'Nhân viên kho',accountant:'Kế toán'};
async function load(){const rows=await api('/users');
document.querySelector('#tbl tbody').innerHTML=rows.map(u=>`<tr>
<td><b>${u.username}</b></td><td>${u.fullname}</td><td>${R[u.role]||u.role}</td>
<td>${u.active?'<span class="badge badge-completed">Hoạt động</span>':'<span class="badge badge-cancelled">Khóa</span>'}</td>
<td><button class="btn btn-sm" onclick='openE(${JSON.stringify(u).replace(/'/g,"&#39;")})'>Sửa</button>
<button class="btn btn-sm btn-warning" onclick="resetPw(${u.id})">Reset MK</button></td></tr>`).join('');}
function cm(){document.getElementById('modal').classList.remove('show');}
function openF(){document.getElementById('mb').innerHTML=`
<h3>Thêm người dùng</h3>
<div class="form-row"><div><label>Username *</label><input id="fu"></div>
<div><label>Họ tên *</label><input id="ffn"></div></div>
<div class="form-row"><div><label>MK *</label><input id="fp" type="password"></div>
<div><label>Vai trò</label><select id="fr">${Object.entries(R).map(([k,v])=>`<option value="${k}">${v}</option>`).join('')}</select></div></div>
<div style="text-align:right;margin-top:16px">
<button class="btn btn-secondary" onclick="cm()">Hủy</button>
<button class="btn" onclick="saveN()">Lưu</button></div>`;
document.getElementById('modal').classList.add('show');}
function openE(u){document.getElementById('mb').innerHTML=`
<h3>Sửa người dùng</h3>
<div class="form-row"><div><label>Username</label><input value="${u.username}" disabled></div>
<div><label>Họ tên *</label><input id="ffn" value="${u.fullname}"></div></div>
<div class="form-row"><div><label>Vai trò</label><select id="fr">${Object.entries(R).map(([k,v])=>`<option value="${k}" ${u.role===k?'selected':''}>${v}</option>`).join('')}</select></div>
<div><label>Trạng thái</label><select id="fa"><option value="1" ${u.active?'selected':''}>Hoạt động</option>
<option value="0" ${!u.active?'selected':''}>Khóa</option></select></div></div>
<div style="text-align:right;margin-top:16px">
<button class="btn btn-secondary" onclick="cm()">Hủy</button>
<button class="btn" onclick="saveE(${u.id})">Lưu</button></div>`;
document.getElementById('modal').classList.add('show');}
async function saveN(){try{await api('/users','POST',{username:document.getElementById('fu').value,
fullname:document.getElementById('ffn').value,password:document.getElementById('fp').value,
role:document.getElementById('fr').value});cm();load();showToast('Đã thêm');}
catch(e){showToast(e.message,true);}}
async function saveE(id){try{await api('/users/'+id,'PUT',{fullname:document.getElementById('ffn').value,
role:document.getElementById('fr').value,active:Number(document.getElementById('fa').value)});
cm();load();showToast('Đã cập nhật');}catch(e){showToast(e.message,true);}}
async function resetPw(id){const pw=prompt('MK mới (≥6 ký tự):');if(!pw)return;
try{await api('/users/'+id+'/reset-password','POST',{password:pw});showToast('Đã reset');}
catch(e){showToast(e.message,true);}}
load();
FILE_END

# ============ public/shop.css ============
cp public/css/style.css public/shop.css
cat >> public/shop.css << 'FILE_END'

/* === SHOP STYLES === */
*{box-sizing:border-box;margin:0;padding:0}
body{font-family:'Segoe UI',Roboto,Tahoma,sans-serif;background:#f5f5f5;color:#333;font-size:14px}
a{color:inherit;text-decoration:none}
.shop-header{background:linear-gradient(180deg,#f53d2d 0%,#ee4d2d 100%);padding:10px 24px;position:sticky;top:0;z-index:100;box-shadow:0 2px 8px rgba(0,0,0,.15)}
.shop-header-inner{max-width:1400px;margin:0 auto;display:flex;align-items:center;gap:20px}
.shop-logo{color:#fff;font-size:24px;font-weight:800;white-space:nowrap}
.shop-search{flex:1;max-width:600px;position:relative}
.shop-search input{width:100%;padding:10px 16px;border:none;border-radius:4px;font-size:15px;outline:none}
.shop-search button{position:absolute;right:4px;top:4px;bottom:4px;background:#fb6b2b;border:none;padding:0 20px;border-radius:3px;color:#fff;cursor:pointer;font-weight:600}
.header-actions{margin-left:auto;display:flex;gap:20px;align-items:center}
.header-actions a{color:#fff;font-size:14px;display:flex;align-items:center;gap:6px}
.header-actions a:hover{opacity:.85}
.cart-btn{position:relative;padding-right:8px}
.cart-badge{position:absolute;top:-8px;right:-12px;background:#fff;color:#ee4d2d;font-size:12px;font-weight:bold;border-radius:10px;padding:1px 6px;min-width:20px;text-align:center}
.banner{max-width:1400px;margin:16px auto;background:linear-gradient(90deg,#fff8e7 0%,#ffe8d6 100%);border-radius:12px;padding:28px 40px;display:flex;justify-content:space-between;align-items:center}
.banner h1{color:#ee4d2d;font-size:26px;margin-bottom:8px}
.banner p{color:#666}
.banner-emoji{font-size:64px}
.cats-wrap{max-width:1400px;margin:0 auto;padding:0 24px 16px}
.cats-title{font-size:16px;font-weight:600;color:#333;margin-bottom:12px}
.cats-scroll{display:flex;gap:12px;overflow-x:auto;padding-bottom:8px}
.cat-item{flex-shrink:0;background:#fff;border-radius:10px;padding:14px 20px;display:flex;flex-direction:column;align-items:center;gap:6px;cursor:pointer;border:2px solid transparent;transition:all .15s;min-width:110px}
.cat-item:hover,.cat-item.active{border-color:#ee4d2d;transform:translateY(-2px)}
.cat-item .emoji{font-size:28px}
.cat-item .name{font-size:13px;text-align:center;line-height:1.3}
.cat-item .count{font-size:11px;color:#888}
.filter-bar{max-width:1400px;margin:0 auto;padding:0 24px 12px;display:flex;align-items:center;gap:12px;flex-wrap:wrap}
.filter-bar .label{font-size:13px;color:#666}
.filter-btn{padding:6px 14px;background:#fff;border:1px solid #e5e5e5;border-radius:3px;cursor:pointer;font-size:13px}
.filter-btn:hover{border-color:#ee4d2d;color:#ee4d2d}
.filter-btn.active{background:#ee4d2d;color:#fff;border-color:#ee4d2d}
.result-count{margin-left:auto;font-size:13px;color:#888}
.product-grid{max-width:1400px;margin:0 auto;padding:0 24px 40px;display:grid;grid-template-columns:repeat(auto-fill,minmax(200px,1fr));gap:14px}
.pcard{background:#fff;border-radius:8px;overflow:hidden;cursor:pointer;transition:transform .2s,box-shadow .2s;display:flex;flex-direction:column;position:relative;border:1px solid #f0f0f0}
.pcard:hover{transform:translateY(-4px);box-shadow:0 8px 24px rgba(238,77,45,.18);border-color:#ee4d2d}
.hot-badge{position:absolute;top:0;left:0;z-index:2;background:linear-gradient(135deg,#ff4757 0%,#ee4d2d 100%);color:#fff;font-size:11px;font-weight:800;padding:4px 10px 4px 8px;border-bottom-right-radius:12px;letter-spacing:.3px;box-shadow:0 2px 6px rgba(238,77,45,.4)}
.discount-badge{position:absolute;top:0;right:0;z-index:2;background:linear-gradient(135deg,#fbbf24 0%,#f59e0b 100%);color:#fff;font-size:12px;font-weight:800;padding:4px 10px;border-bottom-left-radius:12px;box-shadow:0 2px 6px rgba(245,158,11,.4)}
.pcard-img{aspect-ratio:1;background:linear-gradient(135deg,#ffecd2 0%,#fcb69f 100%);display:flex;align-items:center;justify-content:center;font-size:76px;user-select:none;position:relative}
.pcard:hover .pcard-img{background:linear-gradient(135deg,#ffe0b2 0%,#ffb088 100%)}
.pcard-body{padding:10px 12px 12px;flex:1;display:flex;flex-direction:column;gap:6px}
.pcard-name{font-size:13px;line-height:1.4;min-height:36px;overflow:hidden;display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical;font-weight:500;color:#333}
.pcard-meta{display:flex;justify-content:space-between;font-size:11px;color:#888}
.price-row{display:flex;align-items:baseline;gap:8px;flex-wrap:wrap}
.price-current{color:#ee4d2d;font-size:18px;font-weight:800}
.price-original{color:#999;font-size:12px;text-decoration:line-through}
.saving-tag{background:#fff5f2;color:#ee4d2d;font-size:11px;padding:2px 8px;border-radius:3px;font-weight:600;display:inline-block;width:fit-content}
.pcard-add{width:100%;padding:9px;background:linear-gradient(180deg,#fb6b2b 0%,#ee4d2d 100%);color:#fff;border:none;border-radius:4px;cursor:pointer;font-weight:700;font-size:13px;margin-top:auto}
.pcard-add:hover{opacity:.9}
.empty-state{text-align:center;padding:60px 20px;color:#999}
.empty-state .icon{font-size:60px;margin-bottom:12px}
.drawer-backdrop{position:fixed;inset:0;background:rgba(0,0,0,.5);z-index:200;opacity:0;pointer-events:none;transition:opacity .2s}
.drawer-backdrop.show{opacity:1;pointer-events:auto}
.drawer{position:fixed;top:0;right:0;width:440px;max-width:100vw;height:100vh;background:#fff;z-index:201;transform:translateX(100%);transition:transform .25s;display:flex;flex-direction:column}
.drawer.show{transform:translateX(0)}
.drawer-head{padding:16px 20px;border-bottom:1px solid #e5e5e5;display:flex;justify-content:space-between;align-items:center}
.drawer-head h3{color:#ee4d2d;font-size:18px}
.drawer-head button{background:none;border:none;font-size:28px;cursor:pointer;color:#999;line-height:1}
.drawer-body{flex:1;overflow-y:auto;padding:16px 20px}
.drawer-foot{padding:16px 20px;border-top:1px solid #e5e5e5;background:#fafafa}
.drawer-total{font-size:20px;font-weight:700;color:#ee4d2d;text-align:right;margin-bottom:12px}
.cart-line{display:flex;gap:10px;padding:12px 0;border-bottom:1px dashed #eee;align-items:center}
.cart-line .thumb{width:60px;height:60px;background:linear-gradient(135deg,#ffecd2,#fcb69f);border-radius:6px;display:flex;align-items:center;justify-content:center;font-size:30px;flex-shrink:0}
.cart-line .info{flex:1;min-width:0}
.cart-line .info .name{font-size:13px;font-weight:600;line-height:1.3;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.cart-line .info .price{color:#ee4d2d;font-size:14px;font-weight:600;margin-top:4px}
.qty-ctrl{display:flex;align-items:center;gap:4px;margin-top:6px}
.qty-ctrl button{width:26px;height:26px;border:1px solid #ddd;background:#fff;cursor:pointer;border-radius:3px;font-weight:bold}
.qty-ctrl button:hover{background:#f5f5f5}
.qty-ctrl span{min-width:30px;text-align:center;font-size:13px}
.cart-line .del-btn{background:none;border:none;color:#dc2626;font-size:20px;cursor:pointer;padding:4px}
.ck-form label{display:block;font-size:13px;font-weight:600;color:#555;margin:12px 0 4px}
.ck-form input,.ck-form textarea,.ck-form select{width:100%;padding:9px 12px;border:1px solid #ddd;border-radius:4px;font-size:14px;font-family:inherit}
.ck-form input:focus,.ck-form textarea:focus{outline:none;border-color:#ee4d2d}
.ck-summary{background:#fff8e7;border-radius:6px;padding:12px;margin-top:12px;font-size:13px}
.ck-summary .row{display:flex;justify-content:space-between;padding:4px 0}
.ck-summary .row.total{font-size:16px;font-weight:700;color:#ee4d2d;border-top:1px solid #f0e0c0;padding-top:8px;margin-top:4px}
.btn{display:inline-block;padding:10px 20px;border:none;border-radius:4px;cursor:pointer;font-size:14px;font-weight:600;background:#ee4d2d;color:#fff}
.btn:hover{opacity:.9}
.btn-block{width:100%}
.btn-outline{background:#fff;color:#ee4d2d;border:1px solid #ee4d2d}
.btn-outline:hover{background:#fff5f2}
.success-box{text-align:center;padding:20px 0}
.success-box .check{font-size:64px}
.success-box h3{color:#16a34a;margin:12px 0;font-size:22px}
.success-box .code{font-size:26px;font-weight:700;color:#ee4d2d;background:#fff5f2;padding:12px;border-radius:6px;margin:12px 0;letter-spacing:1px}
.success-box p{font-size:13px;color:#666;margin:6px 0}
.success-box .btn{margin-top:16px}
.shop-toast{position:fixed;top:20px;left:50%;transform:translateX(-50%);background:#333;color:#fff;padding:12px 24px;border-radius:6px;z-index:999;display:none;font-size:14px;box-shadow:0 4px 12px rgba(0,0,0,.2)}
.shop-toast.error{background:#dc2626}
.shop-toast.show{display:block}
.pd-wrap{max-width:1200px;margin:24px auto;padding:0 24px}
.breadcrumb{font-size:13px;color:#888;margin-bottom:16px}
.breadcrumb a{color:#ee4d2d}
.pd-main{background:#fff;border-radius:8px;padding:24px;display:grid;grid-template-columns:400px 1fr;gap:32px;box-shadow:0 2px 8px rgba(0,0,0,.05)}
.pd-img{aspect-ratio:1;background:linear-gradient(135deg,#ffecd2,#fcb69f);border-radius:8px;display:flex;align-items:center;justify-content:center;font-size:140px;position:relative}
.pd-info h1{font-size:22px;margin-bottom:12px}
.pd-meta-line{display:flex;gap:20px;font-size:13px;color:#666;margin-bottom:16px}
.pd-meta-line b{color:#ee4d2d}
.pd-price-box{background:linear-gradient(90deg,#fff5f2,#ffe8e0);padding:18px;border-radius:8px;display:flex;align-items:center;gap:16px;margin-bottom:20px}
.pd-price{font-size:32px;color:#ee4d2d;font-weight:800}
.pd-price-original{font-size:16px;color:#999;text-decoration:line-through}
.pd-discount-tag{background:#ee4d2d;color:#fff;padding:3px 10px;border-radius:4px;font-size:13px;font-weight:700}
.pd-attr{display:grid;grid-template-columns:120px 1fr;gap:8px 16px;font-size:14px;margin-bottom:20px}
.pd-attr dt{color:#888}
.pd-attr dd{font-weight:500}
.pd-qty-row{display:flex;align-items:center;gap:16px;margin-bottom:20px}
.pd-qty-ctrl{display:flex;align-items:center}
.pd-qty-ctrl button{width:32px;height:32px;border:1px solid #ddd;background:#fff;cursor:pointer}
.pd-qty-ctrl input{width:60px;height:32px;border:1px solid #ddd;text-align:center;border-left:none;border-right:none;font-size:14px}
.pd-actions{display:flex;gap:12px}
.pd-actions .btn{padding:14px 32px;font-size:15px}
.track-wrap{max-width:800px;margin:32px auto;padding:0 24px}
.track-search{background:#fff;padding:24px;border-radius:8px;box-shadow:0 2px 8px rgba(0,0,0,.05);margin-bottom:24px}
.track-search h2{color:#ee4d2d;margin-bottom:8px}
.track-search p{color:#666;font-size:14px;margin-bottom:16px}
.track-row{display:flex;gap:10px}
.track-row input{flex:1;padding:12px;border:1px solid #ddd;border-radius:4px;font-size:15px}
.order-card{background:#fff;border-radius:8px;padding:20px;margin-bottom:16px;box-shadow:0 1px 4px rgba(0,0,0,.05)}
.order-head{display:flex;justify-content:space-between;align-items:flex-start;padding-bottom:12px;border-bottom:1px solid #eee;margin-bottom:12px}
.order-code{font-size:17px;font-weight:700;color:#ee4d2d}
.order-date{font-size:12px;color:#888;margin-top:4px}
.status-pill{padding:4px 12px;border-radius:12px;font-size:12px;font-weight:600}
.status-pending{background:#fef3c7;color:#92400e}
.status-processing{background:#dbeafe;color:#1e40af}
.status-completed{background:#dcfce7;color:#166534}
.status-cancelled{background:#fee2e2;color:#991b1b}
.timeline{display:flex;justify-content:space-between;margin:16px 0;position:relative;padding-top:8px}
.timeline::before{content:'';position:absolute;left:20px;right:20px;top:16px;height:2px;background:#e5e5e5}
.tl-step{position:relative;flex:1;text-align:center;z-index:1}
.tl-dot{width:18px;height:18px;border-radius:50%;background:#e5e5e5;margin:0 auto 6px;border:3px solid #fff;box-shadow:0 0 0 2px #e5e5e5}
.tl-step.done .tl-dot{background:#16a34a;box-shadow:0 0 0 2px #16a34a}
.tl-step.active .tl-dot{background:#ee4d2d;box-shadow:0 0 0 2px #ee4d2d}
.tl-label{font-size:12px;color:#888}
.tl-step.done .tl-label,.tl-step.active .tl-label{color:#333;font-weight:600}
.order-items{font-size:13px}
.order-item{display:flex;justify-content:space-between;padding:6px 0}
.order-total{text-align:right;font-size:18px;font-weight:700;color:#ee4d2d;padding-top:12px;margin-top:12px;border-top:1px solid #eee}
@media (max-width:768px){
.shop-header{padding:8px 12px}
.shop-logo{font-size:18px}
.header-actions a span.txt{display:none}
.banner{padding:20px}
.banner h1{font-size:18px}
.banner-emoji{font-size:40px}
.product-grid{grid-template-columns:repeat(2,1fr);padding:0 12px 24px;gap:8px}
.pcard-img{font-size:52px}
.pcard-name{font-size:12px}
.price-current{font-size:15px}
.price-original{font-size:11px}
.pcard-add{padding:7px;font-size:12px}
.pd-main{grid-template-columns:1fr}
.pd-img{font-size:100px}
.pd-actions{flex-direction:column}
}
FILE_END

# ============ public/shop.html ============
cat > public/shop.html << 'FILE_END'
<!DOCTYPE html>
<html lang="vi"><head><meta charset="UTF-8"><meta name="viewport" content="width=device-width,initial-scale=1.0">
<title>eMarket - Mua sắm online</title>
<link rel="stylesheet" href="/shop.css"></head>
<body>
<header class="shop-header"><div class="shop-header-inner">
<a href="/shop.html" class="shop-logo">🛒 eMarket</a>
<div class="shop-search">
<input id="searchInput" placeholder="Tìm sản phẩm..." autocomplete="off">
<button onclick="doSearch()">Tìm</button></div>
<div class="header-actions">
<a href="/track.html">📦 <span class="txt">Theo dõi</span></a>
<a href="#" class="cart-btn" onclick="event.preventDefault();openCart()">🛍️ <span class="txt">Giỏ</span>
<span class="cart-badge" id="cartBadge" style="display:none">0</span></a>
<div id="userArea"></div></div></div></header>
<div class="banner"><div><h1>Freeship đơn từ 100.000đ 🎉</h1>
<p>Hàng chính hãng · Giao nhanh 2h · Đổi trả 7 ngày</p></div>
<div class="banner-emoji">🛍️</div></div>
<div class="cats-wrap"><div class="cats-title">Danh mục</div>
<div class="cats-scroll" id="cats"></div></div>
<div class="filter-bar"><span class="label">Sắp xếp:</span>
<button class="filter-btn active" data-sort="" onclick="setSort('',this)">Mới nhất</button>
<button class="filter-btn" data-sort="price_asc" onclick="setSort('price_asc',this)">Giá ↑</button>
<button class="filter-btn" data-sort="price_desc" onclick="setSort('price_desc',this)">Giá ↓</button>
<button class="filter-btn" data-sort="sold" onclick="setSort('sold',this)">Bán chạy</button>
<span class="result-count" id="resultCount"></span></div>
<div class="product-grid" id="grid"></div>
<div class="drawer-backdrop" id="backdrop" onclick="closeCart()"></div>
<div class="drawer" id="drawer">
<div class="drawer-head"><h3 id="drawerTitle">🛍️ Giỏ hàng</h3>
<button onclick="closeCart()">×</button></div>
<div class="drawer-body" id="drawerBody"></div>
<div class="drawer-foot" id="drawerFoot"></div></div>
<div class="shop-toast" id="toast"></div>
<script>
const API='/api/shop';
let categories=[],activeCat=null,sortBy='',searchQuery='';
let cart=JSON.parse(localStorage.getItem('shop_cart')||'[]');
let buyNowItem=null,appliedPromo=null;
const fmt=n=>Number(n||0).toLocaleString('vi-VN')+'đ';
const catEmoji=id=>({1:'🍚',2:'🥤',3:'🍪',4:'🧴',5:'🧂',6:'🥬',7:'🥩'})[id]||'📦';
function saveCart(){localStorage.setItem('shop_cart',JSON.stringify(cart));updateBadge();}
function updateBadge(){const t=cart.reduce((s,c)=>s+c.qty,0);
const b=document.getElementById('cartBadge');b.textContent=t;b.style.display=t>0?'inline-block':'none';}
function showToast(m,e){const t=document.getElementById('toast');t.textContent=m;
t.className='shop-toast show'+(e?' error':'');clearTimeout(t._tm);t._tm=setTimeout(()=>t.classList.remove('show'),2500);}
function currentCustomer(){return JSON.parse(localStorage.getItem('customer_user')||'null');}
function renderUser(){const u=currentCustomer();const el=document.getElementById('userArea');
if(u){el.innerHTML=`<a href="/account.html" style="display:flex;align-items:center;gap:6px;color:#fff">
👤 <span class="txt">${u.fullname}</span>${u.loyalty_card?`<span style="background:#fbbf24;color:#7c2d12;padding:1px 6px;border-radius:8px;font-size:10px;font-weight:bold">${u.loyalty_points||0}</span>`:''}</a>`;}
else{el.innerHTML=`<a href="/login.html" style="color:#fff">👤 <span class="txt">Đăng nhập</span></a>`;}}
async function loadCategories(){categories=await fetch(API+'/categories').then(r=>r.json());
const allC=categories.reduce((s,c)=>s+c.count,0);
document.getElementById('cats').innerHTML=`<div class="cat-item ${!activeCat?'active':''}" onclick="setCat(null)">
<div class="emoji">🏪</div><div class="name">Tất cả</div><div class="count">${allC} SP</div></div>`+
categories.map(c=>`<div class="cat-item ${activeCat===c.id?'active':''}" onclick="setCat(${c.id})">
<div class="emoji">${catEmoji(c.id)}</div><div class="name">${c.name}</div><div class="count">${c.count} SP</div></div>`).join('');}
async function loadProducts(){const p=new URLSearchParams();
if(activeCat)p.set('category_id',activeCat);if(sortBy)p.set('sort',sortBy);if(searchQuery)p.set('q',searchQuery);
const rows=await fetch(API+'/products?'+p).then(r=>r.json());
document.getElementById('resultCount').textContent=rows.length+' sản phẩm';
const g=document.getElementById('grid');
if(!rows.length){g.innerHTML=`<div class="empty-state" style="grid-column:1/-1"><div class="icon">🔍</div><div>Không tìm thấy</div></div>`;return;}
g.innerHTML=rows.map(prod=>{const fp=prod.discount_percent>0?Math.round(prod.sell_price*(100-prod.discount_percent)/100):prod.sell_price;
const sv=prod.discount_percent>0?prod.sell_price-fp:0;
return `<div class="pcard" onclick="location.href='/product.html?id=${prod.id}'">
${prod.is_hot?'<div class="hot-badge">🔥 HOT</div>':''}
${prod.discount_percent>0?`<div class="discount-badge">-${prod.discount_percent}%</div>`:''}
<div class="pcard-img">${catEmoji(prod.category_id)}</div>
<div class="pcard-body">
<div class="pcard-name">${prod.name}</div>
<div class="pcard-meta"><span>⭐ 4.${Math.floor(Math.random()*9)}</span><span>Đã bán ${prod.sold}</span></div>
<div class="price-row"><span class="price-current">${fmt(fp)}</span>
${prod.discount_percent>0?`<span class="price-original">${fmt(prod.sell_price)}</span>`:''}</div>
${sv>0?`<div class="saving-tag">Tiết kiệm ${fmt(sv)}</div>`:''}
<button class="pcard-add" onclick="event.stopPropagation(); addToCart(${JSON.stringify(prod).replace(/'/g,'&#39;')})">🛒 Thêm vào giỏ</button>
</div></div>`;}).join('');}
function setCat(id){activeCat=id;loadCategories();loadProducts();}
function setSort(s,btn){sortBy=s;document.querySelectorAll('.filter-btn').forEach(b=>b.classList.remove('active'));
btn.classList.add('active');loadProducts();}
let sTimer;document.getElementById('searchInput').addEventListener('input',e=>{clearTimeout(sTimer);
searchQuery=e.target.value.trim();sTimer=setTimeout(loadProducts,350);});
function doSearch(){searchQuery=document.getElementById('searchInput').value.trim();loadProducts();}
function effectivePrice(p){return p.discount_percent>0?Math.round(p.sell_price*(100-p.discount_percent)/100):Number(p.sell_price);}
function addToCart(p){const f=cart.find(c=>c.id===p.id);if(f)f.qty++;
else cart.push({id:p.id,name:p.name,price:effectivePrice(p),original:Number(p.sell_price),
discount:p.discount_percent||0,unit:p.unit,qty:1,cat:p.category_id});
saveCart();showToast('Đã thêm "'+p.name+'"');}
function activeItems(){return buyNowItem?[buyNowItem]:cart;}
function openCart(){document.getElementById('backdrop').classList.add('show');
document.getElementById('drawer').classList.add('show');renderCart();}
function closeCart(){document.getElementById('backdrop').classList.remove('show');
document.getElementById('drawer').classList.remove('show');buyNowItem=null;}
function renderCart(){const items=activeItems();
document.getElementById('drawerTitle').textContent=buyNowItem?'⚡ Mua ngay':'🛍️ Giỏ hàng';
const body=document.getElementById('drawerBody'),foot=document.getElementById('drawerFoot');
if(!items.length){body.innerHTML=`<div class="empty-state"><div class="icon">🛒</div><div>Giỏ trống</div></div>`;foot.innerHTML='';return;}
body.innerHTML=items.map((c,i)=>`<div class="cart-line"><div class="thumb">${catEmoji(c.cat)}</div>
<div class="info"><div class="name">${c.name}</div><div class="price">${fmt(c.price)}</div>
<div class="qty-ctrl"><button onclick="changeQty(${i},-1)">−</button><span>${c.qty}</span>
<button onclick="changeQty(${i},1)">+</button></div></div>
<button class="del-btn" onclick="removeItem(${i})">×</button></div>`).join('');
const st=items.reduce((s,c)=>s+c.price*c.qty,0);
foot.innerHTML=`<div class="drawer-total">Tổng: ${fmt(st)}</div>
<button class="btn btn-block" onclick="showCheckout()">Đặt hàng →</button>`;}
function changeQty(i,d){appliedPromo=null;const items=activeItems();items[i].qty+=d;
if(items[i].qty<=0){if(buyNowItem){buyNowItem=null;closeCart();return;}items.splice(i,1);}
if(!buyNowItem)saveCart();renderCart();}
function removeItem(i){appliedPromo=null;const items=activeItems();items.splice(i,1);
if(buyNowItem&&!items.length){buyNowItem=null;closeCart();return;}
if(!buyNowItem)saveCart();renderCart();}
function renderSummary(st,td,pd){const t=Math.max(0,st-td-pd);
return `<div class="row"><span>Tạm tính</span><span>${fmt(st)}</span></div>
${td>0?`<div class="row" style="color:#16a34a"><span>Giảm loại KH</span><span>-${fmt(td)}</span></div>`:''}
${pd>0?`<div class="row" style="color:#16a34a"><span>Mã ${appliedPromo?appliedPromo.code:''}</span><span>-${fmt(pd)}</span></div>`:''}
<div class="row"><span>Ship</span><span style="color:#16a34a">Miễn phí</span></div>
<div class="row total"><span>Tổng</span><span>${fmt(t)}</span></div>`;}
function showCheckout(){const items=activeItems();const st=items.reduce((s,c)=>s+c.price*c.qty,0);
const cust=currentCustomer();
document.getElementById('drawerTitle').textContent='📋 Thông tin đặt hàng';
document.getElementById('drawerBody').innerHTML=`
<div class="ck-form">
<label>Họ tên *</label><input id="ck_name" value="${cust?cust.fullname:''}" placeholder="Nguyễn Văn A">
<label>SĐT *</label><input id="ck_phone" value="${cust?cust.phone:''}" placeholder="0901234567">
<label>Địa chỉ</label><textarea id="ck_addr" rows="2"></textarea>
<label>Ghi chú</label><textarea id="ck_note" rows="2"></textarea>
<label>Thanh toán</label><select id="ck_pay"><option value="COD">COD</option></select>
<label>Mã khuyến mãi</label>
<div style="display:flex;gap:6px"><input id="ck_promo" style="flex:1;text-transform:uppercase">
<button class="btn btn-outline" onclick="applyPromo()" style="white-space:nowrap">Áp dụng</button></div>
<div id="promoMsg" style="font-size:13px;margin-top:6px;min-height:18px"></div></div>
<div class="ck-summary" id="ckSummary">${renderSummary(st,0,0)}</div>
${!cust?`<p style="text-align:center;margin-top:12px;font-size:13px;color:#888">
💡 <a href="/login.html" style="color:#ee4d2d;font-weight:600">Đăng nhập</a> để tích điểm</p>`:''}`;
document.getElementById('drawerFoot').innerHTML=`<div style="display:flex;gap:8px">
<button class="btn btn-outline" style="flex:1" onclick="renderCart()">← Quay lại</button>
<button class="btn" style="flex:2" onclick="placeOrder()">Đặt hàng</button></div>`;}
async function applyPromo(){const code=document.getElementById('ck_promo').value.trim();
const phone=document.getElementById('ck_phone').value.trim();
const msg=document.getElementById('promoMsg');
if(!code){msg.innerHTML='<span style="color:#dc2626">Nhập mã</span>';return;}
const items=activeItems();const st=items.reduce((s,c)=>s+c.price*c.qty,0);
msg.innerHTML='<span style="color:#888">Đang kiểm tra...</span>';
try{const res=await fetch(API+'/check-promo',{method:'POST',headers:{'Content-Type':'application/json'},
body:JSON.stringify({code,subtotal:st,phone})});const data=await res.json();
if(!res.ok)throw new Error(data.error);appliedPromo={code:data.code,discount:data.discount};
msg.innerHTML=`<span style="color:#16a34a">✓ -${fmt(data.discount)}</span>`;
document.getElementById('ckSummary').innerHTML=renderSummary(st,0,data.discount);}
catch(e){appliedPromo=null;msg.innerHTML=`<span style="color:#dc2626">✗ ${e.message}</span>`;
document.getElementById('ckSummary').innerHTML=renderSummary(st,0,0);}}
async function placeOrder(){const name=document.getElementById('ck_name').value.trim();
const phone=document.getElementById('ck_phone').value.trim();const addr=document.getElementById('ck_addr').value.trim();
const note=document.getElementById('ck_note').value.trim();const pay=document.getElementById('ck_pay').value;
if(!name||!phone)return showToast('Nhập đủ tên+SĐT',true);
const items=activeItems();const btn=document.querySelector('#drawerFoot .btn:last-child');
btn.disabled=true;btn.textContent='Đang xử lý...';
const custToken=localStorage.getItem('customer_token');
try{const res=await fetch(API+'/orders',{method:'POST',
headers:custToken?{'Content-Type':'application/json','Authorization':'Bearer '+custToken}:{'Content-Type':'application/json'},
body:JSON.stringify({customer_name:name,customer_phone:phone,customer_address:addr,
items:items.map(c=>({product_id:c.id,quantity:c.qty})),note,payment_method:pay,
promo_code:appliedPromo?appliedPromo.code:null})});
const data=await res.json();if(!res.ok)throw new Error(data.error);
if(buyNowItem)buyNowItem=null;else{cart=[];saveCart();}
document.getElementById('drawerTitle').textContent='✅ Đặt hàng thành công';
document.getElementById('drawerBody').innerHTML=`<div class="success-box"><div class="check">✅</div>
<h3>Đặt hàng thành công!</h3><p>Cảm ơn ${name}!</p>
<p style="margin-top:16px">Mã đơn:</p><div class="code">${data.code}</div>
<p>Tổng: <b style="color:#ee4d2d;font-size:16px">${fmt(data.total)}</b></p>
${data.promo_discount>0?`<p style="color:#16a34a">Mã ${data.promo_code} (-${fmt(data.promo_discount)})</p>`:''}
<p>Theo dõi bằng SĐT <b>${phone}</b></p></div>`;
document.getElementById('drawerFoot').innerHTML=`<a href="/track.html?phone=${encodeURIComponent(phone)}" class="btn btn-block" style="text-align:center">📦 Theo dõi đơn</a>
<button class="btn btn-outline btn-block" style="margin-top:8px" onclick="closeCart();loadProducts();">← Tiếp tục mua</button>`;
loadProducts();}catch(e){showToast(e.message,true);btn.disabled=false;btn.textContent='Đặt hàng';}}
async function init(){renderUser();updateBadge();
await Promise.all([loadCategories(),loadProducts()]);
const p=new URLSearchParams(location.search);const bid=p.get('buynow');
if(bid){try{const prod=await fetch(API+'/products/'+bid).then(r=>r.json());
if(!prod.error){buyNowItem={id:prod.id,name:prod.name,price:effectivePrice(prod),
original:prod.sell_price,discount:prod.discount_percent||0,unit:prod.unit,qty:1,cat:prod.category_id};
openCart();showCheckout();}}catch{}}}
init();
</script></body></html>
FILE_END

# ============ public/product.html ============
cat > public/product.html << 'FILE_END'
<!DOCTYPE html>
<html lang="vi"><head><meta charset="UTF-8"><meta name="viewport" content="width=device-width,initial-scale=1.0">
<title>Chi tiết - eMarket</title><link rel="stylesheet" href="/shop.css"></head>
<body>
<header class="shop-header"><div class="shop-header-inner">
<a href="/shop.html" class="shop-logo">🛒 eMarket</a>
<div class="shop-search"><input id="si" placeholder="Tìm..." onkeydown="if(event.key==='Enter')location.href='/shop.html?q='+encodeURIComponent(this.value)">
<button onclick="location.href='/shop.html?q='+encodeURIComponent(document.getElementById('si').value)">Tìm</button></div>
<div class="header-actions"><a href="/track.html">📦 <span class="txt">Theo dõi</span></a>
<a href="/shop.html">🛍️ <span class="txt">Giỏ</span></a></div></div></header>
<div class="pd-wrap"><div class="breadcrumb"><a href="/shop.html">Trang chủ</a> › <span id="crumbCat">...</span></div>
<div id="pdContent">Đang tải...</div></div>
<div class="shop-toast" id="toast"></div>
<script>
const API='/api/shop';const fmt=n=>Number(n||0).toLocaleString('vi-VN')+'đ';
const catEmoji=id=>({1:'🍚',2:'🥤',3:'🍪',4:'🧴',5:'🧂',6:'🥬',7:'🥩'})[id]||'📦';
let cart=JSON.parse(localStorage.getItem('shop_cart')||'[]');
let product=null,qty=1;
function saveCart(){localStorage.setItem('shop_cart',JSON.stringify(cart));}
function toast(m,e){const t=document.getElementById('toast');t.textContent=m;
t.className='shop-toast show'+(e?' error':'');clearTimeout(t._tm);t._tm=setTimeout(()=>t.classList.remove('show'),2500);}
async function load(){const id=new URLSearchParams(location.search).get('id');
if(!id){location.href='/shop.html';return;}
try{product=await fetch(API+'/products/'+id).then(r=>r.json());
if(product.error)throw new Error(product.error);render();}
catch(e){document.getElementById('pdContent').innerHTML=`<div class="empty-state">
<div class="icon">❌</div><div>${e.message}</div><a href="/shop.html" class="btn" style="margin-top:16px">← Shop</a></div>`;}}
function render(){document.getElementById('crumbCat').textContent=product.category_name||'SP';
document.title=product.name+' - eMarket';
const fp=product.discount_percent>0?Math.round(product.sell_price*(100-product.discount_percent)/100):product.sell_price;
const sv=product.discount_percent>0?product.sell_price-fp:0;
document.getElementById('pdContent').innerHTML=`
<div class="pd-main">
<div class="pd-img">${product.is_hot?'<div class="hot-badge" style="font-size:14px;padding:6px 14px">🔥 HOT</div>':''}${catEmoji(product.category_id)}</div>
<div class="pd-info"><h1>${product.name}</h1>
<div class="pd-meta-line"><span>⭐ 4.8 (${Math.floor(Math.random()*50)+10})</span>
<span>Đã bán <b>${product.sold}</b></span><span style="color:#16a34a">✓ Còn hàng</span></div>
<div class="pd-price-box"><span class="pd-price">${fmt(fp)}</span>
${product.discount_percent>0?`<span class="pd-price-original">${fmt(product.sell_price)}</span>
<span class="pd-discount-tag">-${product.discount_percent}%</span>`:''}
<span style="color:#888;font-size:14px;margin-left:auto">/ ${product.unit}</span></div>
${sv>0?`<div style="color:#16a34a;font-size:14px;margin-bottom:16px">💰 Tiết kiệm ${fmt(sv)}</div>`:''}
<dl class="pd-attr"><dt>Mã vạch</dt><dd>${product.barcode}</dd>
<dt>Danh mục</dt><dd>${product.category_name||'—'}</dd>
<dt>Nhà CC</dt><dd>${product.supplier_name||'—'}</dd>
<dt>Hạn dùng</dt><dd>${product.expiry_date||'—'}</dd>
<dt>Đơn vị</dt><dd>${product.unit}</dd></dl>
<div class="pd-qty-row"><span style="color:#666">SL:</span>
<div class="pd-qty-ctrl"><button onclick="cq(-1)">−</button>
<input id="qi" type="number" value="1" min="1" onchange="sq(this.value)">
<button onclick="cq(1)">+</button></div></div>
<div class="pd-actions"><button class="btn btn-outline" onclick="atc()">🛒 Thêm giỏ</button>
<button class="btn" onclick="bn()">⚡ Mua ngay</button></div></div></div>
${product.related&&product.related.length?`<div style="margin-top:32px">
<h2 style="font-size:18px;margin-bottom:12px">Sản phẩm tương tự</h2>
<div class="product-grid" style="padding:0">${product.related.map(r=>{
const fp2=r.discount_percent>0?Math.round(r.sell_price*(100-r.discount_percent)/100):r.sell_price;
return `<div class="pcard" onclick="location.href='/product.html?id=${r.id}'">
${r.is_hot?'<div class="hot-badge">🔥 HOT</div>':''}
${r.discount_percent>0?`<div class="discount-badge">-${r.discount_percent}%</div>`:''}
<div class="pcard-img">${catEmoji(product.category_id)}</div>
<div class="pcard-body"><div class="pcard-name">${r.name}</div>
<div class="price-row"><span class="price-current">${fmt(fp2)}</span>
${r.discount_percent>0?`<span class="price-original">${fmt(r.sell_price)}</span>`:''}</div></div>
</div>`;}).join('')}</div></div>`:''}`;
document.getElementById('qi').value=qty;}
function cq(d){qty=Math.max(1,qty+d);document.getElementById('qi').value=qty;}
function sq(v){qty=Math.max(1,Number(v)||1);}
function atc(){const fp=product.discount_percent>0?Math.round(product.sell_price*(100-product.discount_percent)/100):Number(product.sell_price);
const f=cart.find(c=>c.id===product.id);if(f)f.qty+=qty;
else cart.push({id:product.id,name:product.name,price:fp,original:product.sell_price,
discount:product.discount_percent||0,unit:product.unit,qty,cat:product.category_id});
saveCart();toast('Đã thêm '+qty+' '+product.name);}
function bn(){location.href='/shop.html?buynow='+product.id;}
load();
</script></body></html>
FILE_END

# ============ public/track.html ============
cat > public/track.html << 'FILE_END'
<!DOCTYPE html>
<html lang="vi"><head><meta charset="UTF-8"><meta name="viewport" content="width=device-width,initial-scale=1.0">
<title>Theo dõi đơn - eMarket</title><link rel="stylesheet" href="/shop.css"></head>
<body>
<header class="shop-header"><div class="shop-header-inner">
<a href="/shop.html" class="shop-logo">🛒 eMarket</a>
<div class="shop-search"><input placeholder="Tìm..." onkeydown="if(event.key==='Enter')location.href='/shop.html?q='+encodeURIComponent(this.value)">
<button onclick="location.href='/shop.html?q='+encodeURIComponent(document.querySelector('.shop-search input').value)">Tìm</button></div>
<div class="header-actions"><a href="/shop.html">🏠 <span class="txt">Shop</span></a>
<a href="/account.html" id="accLink" style="display:none">👤 <span class="txt">TK</span></a></div></div></header>
<div class="track-wrap"><div class="track-search"><h2>📦 Theo dõi đơn</h2>
<p>Nhập số điện thoại đã đặt hàng</p>
<div class="track-row"><input id="phoneInput" placeholder="0901234567">
<button class="btn" onclick="track()">Tra cứu</button></div></div>
<div id="results"></div></div>
<div class="shop-toast" id="toast"></div>
<script>
const fmt=n=>Number(n||0).toLocaleString('vi-VN')+'đ';
const fmtDate=s=>{if(!s)return'';const d=new Date(s.replace(' ','T'));
return d.toLocaleDateString('vi-VN')+' '+d.toLocaleTimeString('vi-VN',{hour:'2-digit',minute:'2-digit'});};
const ST={pending:{l:'Chờ xác nhận',c:'status-pending',s:0},processing:{l:'Đang CB',c:'status-processing',s:1},
completed:{l:'Đã giao',c:'status-completed',s:2},cancelled:{l:'Đã hủy',c:'status-cancelled',s:-1}};
const STEPS=[{l:'Đã đặt'},{l:'Chuẩn bị'},{l:'Đã giao'}];
function toast(m,e){const t=document.getElementById('toast');t.textContent=m;
t.className='shop-toast show'+(e?' error':'');clearTimeout(t._tm);t._tm=setTimeout(()=>t.classList.remove('show'),2500);}
async function track(){const phone=document.getElementById('phoneInput').value.trim();
const el=document.getElementById('results');if(!phone){toast('Nhập SĐT',true);return;}
el.innerHTML='<div class="empty-state">Đang tìm...</div>';
try{const data=await fetch('/api/shop/track?phone='+encodeURIComponent(phone)).then(r=>r.json());
if(!data.orders||!data.orders.length){el.innerHTML=`<div class="empty-state"><div class="icon">📭</div>
<div>Không có đơn cho SĐT <b>${phone}</b></div><a href="/shop.html" class="btn" style="margin-top:16px">← Shop</a></div>`;return;}
el.innerHTML=`<p style="text-align:center;color:#666;margin-bottom:16px">Xin chào <b>${data.customer.fullname}</b> — có <b>${data.orders.length}</b> đơn</p>`+
data.orders.map(oc).join('');}catch(e){el.innerHTML=`<div class="empty-state">${e.message}</div>`;}}
function oc(o){const s=ST[o.status]||{l:o.status,c:'',s:0};const isC=o.status==='cancelled';
return `<div class="order-card"><div class="order-head">
<div><div class="order-code">${o.order_code}</div>
<div class="order-date">${fmtDate(o.created_at)}</div></div>
<span class="status-pill ${s.c}">${s.l}</span></div>
${!isC?`<div class="timeline">${STEPS.map((st,i)=>`<div class="tl-step ${i<s.s?'done':i===s.s?'active':''}">
<div class="tl-dot"></div><div class="tl-label">${st.l}</div></div>`).join('')}</div>`:''}
<div class="order-items">${o.items.map(it=>`<div class="order-item">
<span>${it.product_name} × ${it.quantity}</span><span>${fmt(it.total_price)}</span></div>`).join('')}</div>
${o.promo_code?`<div class="order-item" style="color:#16a34a"><span>🎟️ ${o.promo_code}</span><span>-${fmt(o.promo_discount)}</span></div>`:''}
<div class="order-total">Tổng: ${fmt(o.total)}</div></div>`;}
const up=new URLSearchParams(location.search).get('phone');
if(up){document.getElementById('phoneInput').value=up;track();}
document.getElementById('phoneInput').addEventListener('keydown',e=>{if(e.key==='Enter')track();});
if(localStorage.getItem('customer_token')){document.getElementById('accLink').style.display='flex';}
</script></body></html>
FILE_END

# ============ public/account.html ============
cat > public/account.html << 'FILE_END'
<!DOCTYPE html>
<html lang="vi"><head><meta charset="UTF-8"><meta name="viewport" content="width=device-width,initial-scale=1.0">
<title>Tài khoản - eMarket</title><link rel="stylesheet" href="/shop.css">
<style>.acc-wrap{max-width:900px;margin:24px auto;padding:0 16px}
.acc-tabs{display:flex;gap:4px;background:#fff;border-radius:8px;padding:4px;margin-bottom:16px;box-shadow:0 1px 4px rgba(0,0,0,.05)}
.acc-tabs button{flex:1;padding:12px;border:none;background:none;cursor:pointer;font-size:14px;font-weight:600;color:#666;border-radius:6px}
.acc-tabs button.active{background:#ee4d2d;color:#fff}
.acc-card{background:#fff;border-radius:10px;padding:24px;box-shadow:0 1px 4px rgba(0,0,0,.06);margin-bottom:16px}
.acc-card h3{color:#ee4d2d;font-size:18px;margin-bottom:16px;padding-bottom:12px;border-bottom:1px solid #eee}
.profile-row{display:grid;grid-template-columns:140px 1fr;gap:12px;padding:10px 0;border-bottom:1px dashed #f0f0f0;font-size:14px}
.profile-row:last-child{border-bottom:none}.profile-row dt{color:#888}.profile-row dd{font-weight:500}
.stat-box{display:grid;grid-template-columns:repeat(3,1fr);gap:12px;margin-bottom:20px}
.stat-item{background:linear-gradient(135deg,#fff5f2,#ffe8e0);border-radius:10px;padding:16px;text-align:center}
.stat-item .lbl{font-size:12px;color:#888;margin-bottom:4px}
.stat-item .val{font-size:22px;font-weight:bold;color:#ee4d2d}
.loyalty-card{background:linear-gradient(135deg,#ee4d2d 0%,#f53d2d 100%);color:#fff;border-radius:12px;padding:20px;margin-bottom:16px;position:relative;overflow:hidden}
.loyalty-card::before{content:'⭐';position:absolute;right:20px;top:50%;transform:translateY(-50%);font-size:100px;opacity:.15}
.loyalty-card .card-label{font-size:12px;opacity:.85;margin-bottom:4px}
.loyalty-card .card-num{font-size:22px;font-weight:bold;letter-spacing:2px;font-family:'Courier New',monospace;margin-bottom:12px}
.loyalty-card .card-points{font-size:32px;font-weight:bold}
.loyalty-card .card-points small{font-size:13px;opacity:.85;font-weight:normal}
.loyalty-card.empty{background:linear-gradient(135deg,#9ca3af 0%,#6b7280 100%)}
.loyalty-card.empty::before{content:'💳'}
.order-item-card{border:1px solid #f0f0f0;border-radius:8px;padding:14px;margin-bottom:12px}
.order-item-card .head{display:flex;justify-content:space-between;align-items:center;padding-bottom:10px;margin-bottom:10px;border-bottom:1px dashed #eee}
.order-code-link{font-weight:bold;color:#ee4d2d;font-family:monospace;font-size:15px}
.order-status{padding:3px 10px;border-radius:10px;font-size:12px;font-weight:600}
.st-pending{background:#fef3c7;color:#92400e}.st-processing{background:#dbeafe;color:#1e40af}
.st-completed{background:#dcfce7;color:#166534}.st-cancelled{background:#fee2e2;color:#991b1b}
.order-line{display:flex;justify-content:space-between;padding:4px 0;font-size:13px}
.order-footer{display:flex;justify-content:space-between;align-items:center;margin-top:10px;padding-top:10px;border-top:1px solid #eee}
.order-footer .total{font-size:17px;font-weight:bold;color:#ee4d2d}
.pw-form label{display:block;font-size:13px;font-weight:600;color:#555;margin:12px 0 4px}
.pw-form input{width:100%;padding:10px 12px;border:1px solid #ddd;border-radius:6px;font-size:14px}
.empty-state{text-align:center;padding:40px 20px;color:#999}
.empty-state .icon{font-size:48px;margin-bottom:12px}</style></head>
<body>
<header class="shop-header"><div class="shop-header-inner">
<a href="/shop.html" class="shop-logo">🛒 eMarket</a>
<div class="shop-search"><input placeholder="Tìm..." onkeydown="if(event.key==='Enter')location.href='/shop.html?q='+encodeURIComponent(this.value)">
<button onclick="location.href='/shop.html?q='+encodeURIComponent(document.querySelector('.shop-search input').value)">Tìm</button></div>
<div class="header-actions"><a href="/shop.html">🛍️ Shop</a>
<a href="/track.html">📦 <span class="txt">Theo dõi</span></a></div></div></header>
<div class="acc-wrap" id="app">Đang tải...</div>
<div class="shop-toast" id="toast"></div>
<script>
const API='/api';const fmt=n=>Number(n||0).toLocaleString('vi-VN')+'đ';
const fmtDate=s=>{if(!s)return'';const d=new Date(s.replace(' ','T'));
return d.toLocaleDateString('vi-VN')+' '+d.toLocaleTimeString('vi-VN',{hour:'2-digit',minute:'2-digit'});};
const getToken=()=>localStorage.getItem('customer_token');
const getC=()=>JSON.parse(localStorage.getItem('customer_user')||'null');
const setC=u=>localStorage.setItem('customer_user',JSON.stringify(u));
function logout(){localStorage.removeItem('customer_token');localStorage.removeItem('customer_user');location.href='/login.html';}
function toast(m,e){const t=document.getElementById('toast');t.textContent=m;
t.className='shop-toast show'+(e?' error':'');clearTimeout(t._tm);t._tm=setTimeout(()=>t.classList.remove('show'),2500);}
async function apiAuth(p,m='GET',b=null){const o={method:m,headers:{'Content-Type':'application/json','Authorization':'Bearer '+getToken()}};
if(b)o.body=JSON.stringify(b);const r=await fetch(API+p,o);
if(r.status===401||r.status===403){logout();throw new Error('Hết phiên');}
const d=await r.json().catch(()=>({}));if(!r.ok)throw new Error(d.error||'Lỗi');return d;}
let state={tab:'profile',profile:null,orders:[]};
async function init(){if(!getToken()){location.href='/login.html';return;}
try{await loadAll();render();}catch(e){toast(e.message,true);}}
async function loadAll(){const [p,o]=await Promise.all([apiAuth('/shop/my-profile'),apiAuth('/shop/my-orders')]);
state.profile=p;state.orders=o;
const c=getC()||{};Object.assign(c,{fullname:p.fullname,phone:p.phone,loyalty_points:p.loyalty_points,loyalty_card:p.loyalty_card});setC(c);}
function render(){const app=document.getElementById('app');
app.innerHTML=`<div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:16px">
<h1 style="font-size:22px;color:#333">Xin chào, ${state.profile.fullname} 👋</h1>
<button class="btn btn-outline" onclick="logout()" style="padding:8px 16px">Đăng xuất</button></div>
<div class="acc-tabs">
<button class="${state.tab==='profile'?'active':''}" onclick="setTab('profile')">👤 Thông tin</button>
<button class="${state.tab==='orders'?'active':''}" onclick="setTab('orders')">📦 Đơn (${state.orders.length})</button>
<button class="${state.tab==='password'?'active':''}" onclick="setTab('password')">🔒 Đổi MK</button></div>
<div id="tabContent"></div>`;renderTab();}
function setTab(t){state.tab=t;render();}
function renderTab(){const el=document.getElementById('tabContent');
if(state.tab==='profile')el.innerHTML=rP();
else if(state.tab==='orders')el.innerHTML=rO();
else if(state.tab==='password')el.innerHTML=rW();}
function rP(){const p=state.profile;
return `<div class="acc-card"><h3>Thẻ thân thiết</h3>
${p.loyalty_card?`<div class="loyalty-card"><div class="card-label">THẺ KHÁCH HÀNG THÂN THIẾT</div>
<div class="card-num">${p.loyalty_card}</div><div class="card-label">Điểm</div>
<div class="card-points">${p.loyalty_points} <small>điểm</small></div></div>`:
`<div class="loyalty-card empty"><div class="card-label">CHƯA CÓ THẺ</div>
<div style="font-size:15px;margin-top:12px">Mua đơn từ <b>100.000đ</b> để được cấp thẻ</div></div>`}
<div class="stat-box"><div class="stat-item"><div class="lbl">Điểm</div><div class="val">${p.loyalty_points||0}</div></div>
<div class="stat-item"><div class="lbl">Tổng chi</div><div class="val">${fmt(p.total_spent)}</div></div>
<div class="stat-item"><div class="lbl">Số đơn</div><div class="val">${state.orders.length}</div></div></div></div>
<div class="acc-card"><h3>Thông tin cá nhân</h3>
<dl><div class="profile-row"><dt>Mã KH</dt><dd>${p.code}</dd></div>
<div class="profile-row"><dt>Họ tên</dt><dd>${p.fullname}</dd></div>
<div class="profile-row"><dt>SĐT</dt><dd>${p.phone||'—'}</dd></div>
<div class="profile-row"><dt>Email</dt><dd>${p.email||'—'}</dd></div>
<div class="profile-row"><dt>Địa chỉ</dt><dd>${p.address||'—'}</dd></div>
<div class="profile-row"><dt>Ngày ĐK</dt><dd>${fmtDate(p.created_at)}</dd></div></dl>
<div style="margin-top:16px;text-align:right">
<button class="btn btn-outline" onclick="openEdit()">✏️ Sửa</button></div></div>`;}
const SL={pending:['Chờ xác nhận','st-pending'],processing:['Đang chuẩn bị','st-processing'],
completed:['Đã giao','st-completed'],cancelled:['Đã hủy','st-cancelled']};
function rO(){if(!state.orders.length){return `<div class="acc-card"><div class="empty-state">
<div class="icon">📭</div><div>Chưa có đơn</div>
<a href="/shop.html" class="btn" style="margin-top:16px;display:inline-block">🛍️ Mua sắm</a></div></div>`;}
return state.orders.map(o=>{const[l,c]=SL[o.status]||[o.status,''];
return `<div class="acc-card" style="padding:16px"><div class="order-item-card">
<div class="head"><div><div class="order-code-link">${o.order_code}</div>
<div style="font-size:12px;color:#888;margin-top:2px">${fmtDate(o.created_at)}</div></div>
<span class="order-status ${c}">${l}</span></div>
${o.items.map(it=>`<div class="order-line"><span>${it.product_name} × ${it.quantity}</span>
<span>${fmt(it.total_price)}</span></div>`).join('')}
${o.promo_code?`<div class="order-line" style="color:#16a34a"><span>🎟️ ${o.promo_code}</span>
<span>-${fmt(o.promo_discount)}</span></div>`:''}
<div class="order-footer"><span style="font-size:12px;color:#888">💵 ${o.payment_method}</span>
<span class="total">${fmt(o.total)}</span></div></div></div>`;}).join('');}
function rW(){return `<div class="acc-card"><h3>Đổi mật khẩu</h3><div class="pw-form">
<label>MK hiện tại *</label><input id="oP" type="password">
<label>MK mới * (≥6)</label><input id="nP" type="password">
<label>Nhập lại *</label><input id="nP2" type="password">
<div style="text-align:right;margin-top:16px">
<button class="btn" onclick="chPw()">Đổi MK</button></div></div></div>`;}
async function chPw(){const o=document.getElementById('oP').value;
const n=document.getElementById('nP').value;const n2=document.getElementById('nP2').value;
if(!o||!n)return toast('Nhập đủ',true);if(n.length<6)return toast('MK ≥6 ký tự',true);
if(n!==n2)return toast('MK không khớp',true);
try{await apiAuth('/auth/customer/change-password','POST',{oldPassword:o,newPassword:n});
toast('Đổi MK thành công');document.getElementById('oP').value='';
document.getElementById('nP').value='';document.getElementById('nP2').value='';}
catch(e){toast(e.message,true);}}
function openEdit(){const p=state.profile;
const html=`<div class="drawer-backdrop show" id="eBd" onclick="closeEdit()"></div>
<div class="drawer show" style="width:480px"><div class="drawer-head">
<h3>✏️ Cập nhật</h3><button onclick="closeEdit()">×</button></div>
<div class="drawer-body"><div class="pw-form">
<label>Họ tên *</label><input id="ep_fn" value="${p.fullname}">
<label>Email</label><input id="ep_em" value="${p.email||''}">
<label>Địa chỉ</label><textarea id="ep_ad" rows="3" style="width:100%;padding:10px 12px;border:1px solid #ddd;border-radius:6px;font-size:14px;font-family:inherit">${p.address||''}</textarea>
<p style="font-size:12px;color:#888;margin-top:12px">💡 SĐT không đổi được.</p></div></div>
<div class="drawer-foot"><button class="btn btn-block" onclick="saveP()">Lưu</button></div></div>`;
const w=document.createElement('div');w.id='eW';w.innerHTML=html;document.body.appendChild(w);}
function closeEdit(){const e=document.getElementById('eW');if(e)e.remove();}
async function saveP(){const fn=document.getElementById('ep_fn').value.trim();
const em=document.getElementById('ep_em').value.trim();const ad=document.getElementById('ep_ad').value.trim();
if(!fn)return toast('Nhập tên',true);
try{const r=await fetch(API+'/shop/update-profile',{method:'PUT',
headers:{'Content-Type':'application/json','Authorization':'Bearer '+getToken()},
body:JSON.stringify({fullname:fn,email:em,address:ad})});
const d=await r.json();if(!r.ok)throw new Error(d.error);
closeEdit();await loadAll();render();toast('Đã cập nhật');}catch(e){toast(e.message,true);}}
init();
</script></body></html>
FILE_END

echo ""
echo "✅ Setup2 hoàn tất! Tất cả file frontend đã có."
echo ""
echo "Bước tiếp theo:"
echo "  npm install"
echo "  npm run seed"
echo "  npm start"
echo ""
echo "Sau đó mở: http://localhost:3000"
echo ""