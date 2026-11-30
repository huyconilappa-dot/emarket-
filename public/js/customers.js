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
