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
