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
