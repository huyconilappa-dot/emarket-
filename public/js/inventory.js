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
