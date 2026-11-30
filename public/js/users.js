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
