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
