'use client';

import { useState } from 'react';
import type { Rates } from '@/lib/rates';

const money = (cents: number) =>
  (cents / 100).toLocaleString('en-US', { minimumFractionDigits: 2, maximumFractionDigits: 2 });

/** The same sum as the backend: the fee is a percentage, rounded to cents. */
export default function Calculator({ rates, appUrl }: { rates: Rates; appUrl: string }) {
  const [amount, setAmount] = useState('100');
  const [from, setFrom] = useState('USD');
  const to = from === 'USD' ? 'USDT' : 'USD';

  const text = amount.trim().replace(/,/g, '');
  const valid = /^\d{1,9}(\.\d{1,2})?$/.test(text) && Number(text) > 0;
  const rate = rates[to];
  const cents = Math.round(Number(text) * 100);
  const fee = Math.round((cents * Math.round((rate ?? 0) * 100)) / 10000);
  const known = valid && rate !== undefined;

  let note = '';
  if (!valid) note = 'Enter an amount such as 100 or 25.50.';
  else if (!known) note = 'The fee is not available right now. The app shows it before you confirm.';

  return (
    <form className="screen" aria-label="Exchange calculator" onSubmit={(e) => e.preventDefault()}>
      <h2>Exchange</h2>
      <div className="field">
        <label htmlFor="amount">You send</label>
        <div>
          <input
            id="amount" inputMode="decimal" autoComplete="off"
            value={amount} onChange={(e) => setAmount(e.target.value)}
          />
          <b className="coin">{from}</b>
        </div>
      </div>
      <button type="button" className="swap" aria-label="Switch direction" onClick={() => setFrom(to)}>
        <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M8 4v15M4 15l4 4 4-4M16 20V5M12 9l4-4 4 4" /></svg>
      </button>
      <div className="field out">
        <span>You receive</span>
        <div>
          <output htmlFor="amount">{known ? money(cents - fee) : '–'}</output>
          <b className="coin">{to}</b>
        </div>
      </div>
      <dl>
        <dt>Service fee{rate !== undefined && ` (${rate}%)`}</dt>
        <dd>{known ? `${money(fee)} ${from}` : '–'}</dd>
      </dl>
      <p className="note" role="status">{note}</p>
      <a className="btn orange" href={appUrl}>Continue</a>
    </form>
  );
}
