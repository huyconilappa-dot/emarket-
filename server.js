const express = require('express');
const cors = require('cors');
const path = require('path');
const fs = require('fs');

const app = express();
app.use(cors());
app.use(express.json({ limit: '10mb' }));
app.use(express.static(path.join(__dirname, 'public')));

app.use('/api/auth', require('./routes/auth'));
app.use('/api/users', require('./routes/users'));
app.use('/api/categories', require('./routes/categories'));
app.use('/api/suppliers', require('./routes/suppliers'));
app.use('/api/warehouses', require('./routes/warehouses'));
app.use('/api/customer-types', require('./routes/customer-types'));
app.use('/api/products', require('./routes/products'));
app.use('/api/customers', require('./routes/customers'));
app.use('/api/orders', require('./routes/orders'));
app.use('/api/inventory', require('./routes/inventory'));
app.use('/api/reports', require('./routes/reports'));
app.use('/api/backup', require('./routes/backup'));
app.use('/api/promotions', require('./routes/promotions'));
app.use('/api/shop', require('./routes/shop'));

app.get('/api/health', (req, res) => res.json({ status: 'ok' }));
app.get('/', (req, res) => res.redirect('/dashboard.html'));

app.use((err, req, res, next) => { console.error(err); res.status(500).json({ error: err.message }); });

function dailyBackup() {
  try {
    const dir = path.join(__dirname, 'backups');
    if (!fs.existsSync(dir)) fs.mkdirSync(dir, { recursive: true });
    const ts = new Date().toISOString().replace(/[:.]/g, '-').slice(0, 19);
    fs.copyFileSync(path.join(__dirname, 'emarket.db'), path.join(dir, `emarket-${ts}.db`));
  } catch (e) { console.error('Backup:', e.message); }
}
setTimeout(dailyBackup, 5000);
setInterval(dailyBackup, 86400000);

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
  console.log(`🛒 eMarket: http://localhost:${PORT}`);
  console.log(`   Shop:    http://localhost:${PORT}/shop.html`);
  console.log(`   Login:   http://localhost:${PORT}/login.html`);
});
