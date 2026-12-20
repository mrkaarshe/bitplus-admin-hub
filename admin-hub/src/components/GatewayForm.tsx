import type { FormEvent } from 'react';
import { SHOW_WAAFI } from '../features';
import type { Gateway } from '../types';
import { fields } from '../ui';

interface Props {
  /** The gateway being edited; leave out to add a new one. */
  gateway?: Gateway;
  busy: boolean;
  onSave: (values: Partial<Gateway>, form: HTMLFormElement) => void;
  onCancel?: () => void;
}

/** Where customers send their money: used both to add and to edit a gateway. */
export default function GatewayForm({ gateway: g, busy, onSave, onCancel }: Props) {
  const submit = (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    onSave({ ...g, ...fields(e) }, e.currentTarget);
  };
  return (
    <form className="form" style={{ marginTop: 16 }} onSubmit={submit}>
      <h3>{g ? `Edit ${g.gateway}` : 'Add a gateway'}</h3>
      <div className="cols">
        <label>Gateway name <input name="gateway" defaultValue={g?.gateway} placeholder="EVC Plus" required /></label>
        <label>Currency
          <select name="payment_type" defaultValue={g?.payment_type ?? 'USD'}><option>USD</option><option>USDT</option></select>
        </label>
      </div>
      <div className="cols">
        <label>Number / wallet address <input name="number" defaultValue={g?.number} required /></label>
        <label>Dial script <input name="manual_script" defaultValue={g?.manual_script} placeholder="*712*0610000001*{amount}#" /></label>
      </div>
      <label>Logo URL (optional) <input name="logo" defaultValue={g?.logo} placeholder="https://…" /></label>
      <p className="muted small" style={{ margin: 0 }}>
        {'In the dial script, {amount} is replaced by the amount and {number} by the number above. Leave it empty for a USDT wallet.'}
      </p>
      {SHOW_WAAFI && (
        <label>How payments are collected
          <select name="provider" defaultValue={g?.provider ?? 'manual'}>
            <option value="manual">Manual – customer pays, staff verify</option>
            <option value="waafi">WaafiPay – prompt sent to the customer's phone (USD only)</option>
          </select>
        </label>
      )}
      <div className="row">
        <button className="btn" disabled={busy}>{g ? 'Save gateway' : 'Add gateway'}</button>
        {onCancel && <button type="button" className="btn ghost" onClick={onCancel}>Cancel</button>}
      </div>
    </form>
  );
}
