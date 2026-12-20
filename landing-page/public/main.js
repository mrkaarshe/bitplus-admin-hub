const $ = (id) => document.getElementById(id);
const config = window.BITPLUS ?? {};

// ---- links and contacts from the settings; whatever is not set stays hidden
for (const a of document.querySelectorAll('[data-link]')) {
  const url = config[a.dataset.link + 'Url'];
  a.hidden = !url;
  if (url) a.href = url;
}
for (const a of document.querySelectorAll('[data-contact]')) {
  const value = config[a.dataset.contact];
  a.hidden = !value;
  a.textContent = value ?? '';
  a.href = a.dataset.contact === 'phone' ? 'tel:' + (value ?? '').replace(/[^+\d]/g, '') : 'mailto:' + value;
}
$('year').textContent = new Date().getFullYear();

// ---- calculator: the same sum as the backend, with the live fee
let from = 'USD';
let to = 'USDT';
let rates = null; // { USD: 2, USDT: 2 }, percent by the currency received
const money = (cents) => (cents / 100).toLocaleString('en-US', { minimumFractionDigits: 2 });

function show() {
  $('from').textContent = from;
  $('to').textContent = to;
  const text = $('amount').value.trim().replace(/,/g, '');
  const valid = /^\d{1,9}(\.\d{1,2})?$/.test(text) && Number(text) > 0;
  const rate = rates?.[to];
  $('pct').textContent = rate === undefined ? '' : `(${rate}%)`;
  if (!valid || rate === undefined) {
    $('get').textContent = $('fee').textContent = '–';
    if (valid && rates) $('note').textContent = 'Khidmadda hadda lama heli karo. App-ka ayaa ku tusi doona.';
    else $('note').textContent = valid ? '' : 'Geli lacag sax ah, tusaale 100 ama 25.50.';
    return;
  }
  const cents = Math.round(Number(text) * 100);
  const fee = Math.round((cents * Math.round(rate * 100)) / 10000);
  $('fee').textContent = `${money(fee)} ${from}`;
  $('get').textContent = money(cents - fee);
  $('note').textContent = '';
}

$('amount').addEventListener('input', show);
$('calc').addEventListener('submit', (e) => e.preventDefault());
$('swap').addEventListener('click', () => {
  [from, to] = [to, from];
  show();
});

fetch('/api/v1/rates')
  .then((r) => r.json())
  .then((r) => { rates = Object.fromEntries(r.data.map((x) => [x.currency, Number(x.rate)])); })
  .catch(() => { rates = {}; })
  .finally(show);
show();
