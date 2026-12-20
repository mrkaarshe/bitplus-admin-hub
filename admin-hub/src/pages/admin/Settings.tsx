import { useState, type FormEvent } from 'react';
import { api } from '../../api';
import GatewayForm from '../../components/GatewayForm';
import { SHOW_WAAFI } from '../../features';
import type { AppConfig, Gateway, Rate } from '../../types';
import { Badge, EmptyRow, fields, loadState, PageHead, useAction, useLoad, useToast } from '../../ui';

function RateRow({ rate }: { rate: Rate }) {
  const toast = useToast();
  const [run, busy] = useAction();
  const [form, setForm] = useState({ rate: String(Number(rate.rate)), broker_rate: String(Number(rate.broker_rate)), description: rate.description });
  const bind = (key: keyof typeof form) => ({
    value: form[key],
    onChange: (e: { target: { value: string } }) => setForm({ ...form, [key]: e.target.value }),
  });
  const save = () =>
    run(async () => {
      await api('/admin/rates/' + rate.currency, {
        method: 'PUT',
        body: { rate: form.rate || '0', broker_rate: form.broker_rate || '0', description: form.description },
      });
      toast(rate.currency + ' rate saved');
    });
  return (
    <tr>
      <td><b>{rate.currency}</b></td>
      <td><input type="number" min="0" max="100" step="0.01" aria-label="Service fee percent" {...bind('rate')} /></td>
      <td><input type="number" min="0" max="100" step="0.01" aria-label="Broker share percent" {...bind('broker_rate')} /></td>
      <td><input aria-label="Description" {...bind('description')} /></td>
      <td><button className="btn sm" disabled={busy} onClick={save}>Save</button></td>
    </tr>
  );
}

export default function Settings() {
  const toast = useToast();
  const [run, busy] = useAction();
  const [editing, setEditing] = useState<Gateway | null>(null);
  const q = useLoad(() => Promise.all([api<Rate[]>('/rates'), api<Gateway[]>('/admin/gateways'), api<AppConfig>('/admin/config')]));
  if (!q.data) return loadState(q);
  const [rates, gateways, cfg] = q.data;

  const saveGateway = (values: Partial<Gateway>, form: HTMLFormElement) =>
    run(async () => {
      if (editing) await api('/admin/gateways/' + editing.id, { method: 'PUT', body: values });
      else await api('/admin/gateways', { method: 'POST', body: values });
      toast('Gateway saved');
      form.reset();
      setEditing(null);
      q.reload();
    });

  const toggleGateway = (g: Gateway) =>
    run(async () => {
      await api('/admin/gateways/' + g.id, { method: 'PUT', body: { ...g, enabled: !g.enabled } });
      q.reload();
    });

  const setProvider = (g: Gateway) =>
    run(async () => {
      await api('/admin/gateways/' + g.id, { method: 'PUT', body: { ...g, provider: g.provider === 'waafi' ? 'manual' : 'waafi' } });
      q.reload();
    });

  const deleteGateway = (g: Gateway) => {
    if (!confirm(`Delete gateway "${g.gateway}"?`)) return;
    run(async () => {
      await api('/admin/gateways/' + g.id, { method: 'DELETE' });
      setEditing(null);
      q.reload();
    });
  };

  const saveConfig = (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    // Keep settings that have no visible field (such as the hidden WaafiPay keys).
    const body = { ...cfg, ...fields(e) };
    run(async () => {
      await api('/admin/config', { method: 'PUT', body });
      toast('Settings saved');
      q.reload();
    });
  };

  const cf = (name: string, label: string) => (
    <label>{label} <input name={name} defaultValue={cfg[name]} /></label>
  );

  return (
    <>
      <PageHead title="Rates & gateways" sub="Fees, where customers pay, and app settings." />
      <div className="stack">
        <div className="card">
          <h3>Exchange rates</h3>
          <p className="muted small" style={{ marginTop: -8 }}>
            The service fee % is taken from the currency the customer receives. The broker % is the broker's share of that fee.
          </p>
          <div className="table-wrap">
            <table>
              <thead>
                <tr><th>Customer receives</th><th>Service fee %</th><th>Broker share %</th><th>Description</th><th /></tr>
              </thead>
              <tbody>{rates.map((r) => <RateRow key={r.currency} rate={r} />)}</tbody>
            </table>
          </div>
        </div>

        <div className="card">
          <h3>Payment gateways</h3>
          <div className="table-wrap">
            <table>
              <thead>
                <tr><th>Gateway</th><th>Currency</th>{SHOW_WAAFI && <th>Collection</th>}<th>Number / address</th><th>Dial script</th><th>Status</th><th /></tr>
              </thead>
              <tbody>
                {gateways.length === 0 && <EmptyRow cols={7}>No gateways yet.</EmptyRow>}
                {gateways.map((g) => (
                  <tr key={g.id}>
                    <td><b>{g.gateway}</b></td>
                    <td>{g.payment_type}</td>
                    {SHOW_WAAFI && <td>{g.provider === 'waafi' ? 'WaafiPay prompt' : 'Manual'}</td>}
                    <td className="small">{g.number}</td>
                    <td className="small">{g.manual_script}</td>
                    <td><Badge status={g.enabled ? 'Active' : 'Disabled'} /></td>
                    <td className="row">
                      <button className="btn ghost sm" disabled={busy} onClick={() => setEditing(g)}>Edit</button>
                      <button className="btn ghost sm" disabled={busy} onClick={() => toggleGateway(g)}>{g.enabled ? 'Disable' : 'Enable'}</button>
                      {SHOW_WAAFI && g.payment_type === 'USD' && (
                        <button className="btn ghost sm" disabled={busy} onClick={() => setProvider(g)}>
                          {g.provider === 'waafi' ? 'Make manual' : 'Use WaafiPay'}
                        </button>
                      )}
                      <button className="btn danger sm" disabled={busy} onClick={() => deleteGateway(g)}>Delete</button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          <GatewayForm
            key={editing?.id ?? 'new'}
            gateway={editing ?? undefined}
            busy={busy}
            onSave={saveGateway}
            onCancel={editing ? () => setEditing(null) : undefined}
          />
        </div>

        <form className="card form" onSubmit={saveConfig}>
          <h3>App settings</h3>
          <div className="cols">{cf('app_title', 'App title')}{cf('app_subtitle', 'App subtitle')}</div>
          <div className="cols">{cf('app_version', 'App version')}{cf('contact_number', 'Contact number')}</div>
          <div className="cols">{cf('notification_email', 'Payment-verification e-mail')}{cf('network', 'USDT network')}</div>
          <div className="cols">{cf('evc_number', 'EVC number')}{cf('edahab_number', 'eDahab number')}</div>
          <div className="cols">{cf('salaam_account_number', 'Salaam account number')}{cf('dahabshiil_account_number', 'Dahabshiil account number')}</div>
          {cf('usdt_token', 'USDT wallet address')}
          {SHOW_WAAFI && (
            <>
              <h3 style={{ marginTop: 8 }}>WaafiPay merchant account</h3>
              <p className="muted small" style={{ marginTop: -8 }}>
                Used to send payment prompts for gateways set to WaafiPay. Leave empty to keep every gateway manual.
              </p>
              <div className="cols">{cf('merchantuid', 'Merchant UID')}{cf('apiuserid', 'API user ID')}</div>
              <label>API key <input name="apikey" type="password" defaultValue={cfg.apikey} autoComplete="off" /></label>
            </>
          )}
          <div><button className="btn" disabled={busy}>Save settings</button></div>
        </form>
      </div>
    </>
  );
}
