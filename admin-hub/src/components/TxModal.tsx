import { useEffect, useState } from 'react';
import { api } from '../api';
import { useApp } from '../app-context';
import { SHOW_WAAFI } from '../features';
import type { TxDetail } from '../types';
import { Badge, dialScript, loadState, money, useAction, useLoad, useToast, when } from '../ui';

const LABELS: Record<string, string> = {
  'Payment Verification': 'Mark payment sent',
  Processing: 'Payment verified → process',
  Completed: 'Mark completed',
  Canceled: 'Cancel',
  Failed: 'Mark failed',
};

function Field({ label, value }: { label: string; value: string }) {
  return (
    <div>
      <small>{label}</small>
      <b>{value}</b>
    </div>
  );
}

/** Transaction details, payment instructions, timeline and the status actions the viewer may take. */
export default function TxModal({ id, onClose }: { id: number; onClose: () => void }) {
  const { bump } = useApp();
  const toast = useToast();
  const [run, busy] = useAction();
  const [notify, setNotify] = useState(true);
  const [note, setNote] = useState({ title: '', text: '' });
  const q = useLoad(() => api<TxDetail>('/transactions/' + id), [id]);

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => e.key === 'Escape' && onClose();
    document.addEventListener('keydown', onKey);
    return () => document.removeEventListener('keydown', onKey);
  }, [onClose]);

  const setStatus = (status: string) => {
    const destructive = status === 'Canceled' || status === 'Failed';
    if (destructive && !confirm(`Mark this transaction as ${status}?`)) return;
    run(async () => {
      await api(`/transactions/${id}/status`, {
        method: 'POST',
        body: { status, send_notification: notify, notification_title: note.title, notification_text: note.text },
      });
      toast('Status changed to ' + status);
      setNote({ title: '', text: '' });
      q.reload();
      bump();
    });
  };

  // Sends the WaafiPay prompt to the customer's phone and waits for their PIN.
  const requestPayment = () =>
    run(async () => {
      try {
        await api(`/transactions/${id}/pay`, { method: 'POST' });
        toast('Payment received. The transaction is now processing.');
      } finally {
        q.reload();
        bump();
      }
    });

  const resolve = (paymentId: number, received: boolean) => {
    const question = received
      ? 'Confirm that this money arrived in the merchant account? The transaction will move to Processing.'
      : 'Confirm that this money did NOT arrive? The customer will be able to pay again.';
    if (!confirm(question)) return;
    run(async () => {
      await api(`/admin/payments/${paymentId}/resolve`, { method: 'POST', body: { received } });
      q.reload();
      bump();
    });
  };

  const body = () => {
    if (!q.data) return loadState(q);
    const { transaction: t, history, allowed_statuses, payments, can_request_payment } = q.data;
    const script = dialScript(t.manual_script, Number(t.amount), t.gateway_number);
    const join = (...parts: string[]) => parts.filter(Boolean).join(' · ');
    return (
      <>
        <div className="row between">
          <div>
            <h2>{t.code}</h2>
            <span className="muted small">{when(t.created_at)}</span>
          </div>
          <Badge status={t.exchange_status} />
        </div>

        {t.exchange_status === 'Pending' && t.gateway_name && (
          <div className="pay">
            <b>Send {money(t.amount)} {t.from_exchange} via {t.gateway_name}</b>
            <div>
              {t.gateway_number && <>To: <code>{t.gateway_number}</code> </>}
              {script && <>Dial: <code>{script}</code></>}
            </div>
          </div>
        )}

        <div className="kv">
          <Field label="Customer" value={join(t.full_name, t.number)} />
          <Field label="Amount sent" value={`${money(t.amount)} ${t.from_exchange}`} />
          <Field label={`Service fee (${Number(t.rate)}%)`} value={`${money(t.service_fee)} ${t.from_exchange}`} />
          <Field label={`Broker share (${Number(t.broker_rate)}%)`} value={`${money(t.broker_fee)} ${t.from_exchange}`} />
          <Field label="Customer receives" value={`${money(t.balance)} ${t.to_exchange}`} />
          <Field label="From" value={join(t.from_name, t.from_number, t.from_network)} />
          <Field label="Deliver to" value={join(t.to_name, t.to_number, t.to_network)} />
          {t.gateway_name && <Field label="Paid to" value={join(t.gateway_name, t.gateway_number)} />}
        </div>

        <div>
          <h3 style={{ marginBottom: 10 }}>Progress</h3>
          <ul className="timeline">
            {history.map((h) => (
              <li key={h.id}>
                <Badge status={h.status} /> <span className="muted small">{when(h.created_at)}</span>
                {h.notification_text && <div className="small muted">{h.notification_text}</div>}
              </li>
            ))}
          </ul>
        </div>

        {SHOW_WAAFI && (payments.length > 0 || can_request_payment) && (
          <div>
            <h3 style={{ marginBottom: 10 }}>WaafiPay payment</h3>
            {payments.map((p) => (
              <div key={p.id} className="note" style={{ marginBottom: 8 }}>
                <Badge status={p.state} /> <b className="num">{money(p.amount)} {p.currency}</b> from {p.payer_account}
                <span className="muted small"> · {when(p.created_at)}</span>
                <div className="small muted">
                  {p.reference_id}{p.provider_transaction_id && ` · Waafi ID ${p.provider_transaction_id}`}{p.message && ` · ${p.message}`}
                </div>
                {(p.state === 'UNKNOWN' || p.state === 'PENDING') && (
                  <div className="row" style={{ marginTop: 8 }}>
                    <span className="small">Check the merchant account, then:</span>
                    <button className="btn sm" disabled={busy} onClick={() => resolve(p.id, true)}>Money received</button>
                    <button className="btn danger sm" disabled={busy} onClick={() => resolve(p.id, false)}>Not received</button>
                  </div>
                )}
              </div>
            ))}
            {can_request_payment && (
              <button className="btn" disabled={busy} onClick={requestPayment}>
                {busy ? 'Waiting for the customer to approve…' : `Send payment request to ${t.from_number}`}
              </button>
            )}
          </div>
        )}

        {allowed_statuses.length > 0 && (
          <div className="form">
            <label className="row" style={{ fontWeight: 400 }}>
              <input type="checkbox" checked={notify} onChange={(e) => setNotify(e.target.checked)} style={{ width: 'auto' }} />
              Send notification to the customer
            </label>
            {notify && (
              <div className="cols">
                <label>Notification title
                  <input placeholder="Transaction Update" value={note.title} onChange={(e) => setNote({ ...note, title: e.target.value })} />
                </label>
                <label>Notification text
                  <input placeholder="Default text for the new status" value={note.text} onChange={(e) => setNote({ ...note, text: e.target.value })} />
                </label>
              </div>
            )}
          </div>
        )}
        <div className="row">
          {allowed_statuses.map((s) => (
            <button
              key={s}
              className={'btn' + (s === 'Canceled' || s === 'Failed' ? ' danger' : '')}
              disabled={busy}
              onClick={() => setStatus(s)}
            >
              {LABELS[s] ?? s}
            </button>
          ))}
          <span className="grow" />
          <button className="btn ghost" onClick={onClose}>Close</button>
        </div>
      </>
    );
  };

  return (
    <div className="modal" onClick={(e) => e.target === e.currentTarget && onClose()}>
      <div className="sheet" role="dialog" aria-modal="true">{body()}</div>
    </div>
  );
}
