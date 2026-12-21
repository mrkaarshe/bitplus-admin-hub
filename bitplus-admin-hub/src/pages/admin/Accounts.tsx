import { useState, type FormEvent } from 'react';
import { api } from '../../api';
import { useApp } from '../../app-context';
import type { Account, AccountTx, LedgerEntry } from '../../types';
import { Badge, EmptyRow, fields, loadState, money, PageHead, useAction, useLoad, useToast, when } from '../../ui';

export default function Accounts() {
  const { version } = useApp();
  const toast = useToast();
  const [run, busy] = useAction();
  const [filter, setFilter] = useState(0); // account id, 0 = all accounts
  const q = useLoad(() => {
    const qs = filter ? '?account_id=' + filter : '';
    return Promise.all([
      api<Account[]>('/admin/accounts'),
      api<AccountTx[]>('/admin/account-transactions' + qs),
      api<LedgerEntry[]>('/admin/ledger' + qs),
    ]);
  }, [filter, version]);

  if (!q.data) return loadState(q);
  const [accounts, txs, ledger] = q.data;
  const options = accounts.map((a) => <option key={a.id} value={a.id}>{a.name}</option>);

  const postTx = (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    const form = e.currentTarget;
    const f = fields(e);
    run(async () => {
      const t = await api<AccountTx>('/admin/account-transactions', { method: 'POST', body: { ...f, account_id: Number(f.account_id) } });
      toast(`${t.type} posted: ${t.code}`);
      form.reset();
      q.reload();
    });
  };

  const createAccount = (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    const form = e.currentTarget;
    const body = fields(e);
    run(async () => {
      const a = await api<Account>('/admin/accounts', { method: 'POST', body });
      toast('Account created: ' + a.name);
      form.reset();
      q.reload();
    });
  };

  const cancelTx = (t: AccountTx) => {
    if (!confirm(`Cancel ${t.code}? A reversing entry will be posted.`)) return;
    run(async () => {
      await api(`/admin/account-transactions/${t.id}/cancel`, { method: 'POST' });
      toast(t.code + ' canceled');
      q.reload();
    });
  };

  // Only manual, still-active movements can be canceled here; exchange
  // movements are reversed by canceling the exchange.
  const cancelable = (t: AccountTx) => !t.canceled_at && !t.reverses_id && !t.bit_transaction_id;

  return (
    <>
      <PageHead title="Accounts & ledger" sub="Balances, manual deposits and withdrawals, and every movement." />
      <div className="stack">
        <div className="grid-3">
          {accounts.map((a) => (
            <div className="stat" key={a.id}>
              <span>{a.name}</span>
              <b>{money(a.balance)} <small className="muted">{a.currency}</small></b>
              <Badge status={a.status} />
            </div>
          ))}
        </div>

        <div className="grid-2">
          <form className="card form" onSubmit={postTx}>
            <h3>Deposit / withdraw</h3>
            <label>Account <select name="account_id" required defaultValue={filter || undefined}>{options}</select></label>
            <div className="cols">
              <label>Type <select name="type"><option>Deposit</option><option>Withdraw</option></select></label>
              <label>Amount <input name="amount" type="number" min="0.01" step="0.01" required /></label>
            </div>
            <label>Remarks <input name="remarks" /></label>
            <div><button className="btn" disabled={busy}>Post transaction</button></div>
          </form>
          <form className="card form" onSubmit={createAccount}>
            <h3>New account</h3>
            <label>Account name <input name="account_name" required /></label>
            <div className="cols">
              <label>Currency <select name="currency"><option>USD</option><option>USDT</option></select></label>
              <label>Type <select name="account_type"><option>Wallet</option><option>Bank</option><option>System</option></select></label>
            </div>
            <div className="cols">
              <label>Account number <input name="account_number" /></label>
              <label>Network <input name="network" /></label>
            </div>
            <div><button className="btn ghost" disabled={busy}>Create account</button></div>
          </form>
        </div>

        <div className="card">
          <div className="row between" style={{ marginBottom: 10 }}>
            <h3>Account transactions</h3>
            <label className="row">Show
              <select value={filter} onChange={(e) => setFilter(Number(e.target.value))}>
                <option value={0}>All accounts</option>
                {options}
              </select>
            </label>
          </div>
          <div className="table-wrap">
            <table>
              <thead>
                <tr><th>Code</th><th>Account</th><th>Type</th><th className="right">Amount</th><th className="right">New balance</th><th>Remarks</th><th>Date</th><th /></tr>
              </thead>
              <tbody>
                {txs.length === 0 && <EmptyRow cols={8}>No account transactions yet.</EmptyRow>}
                {txs.map((t) => (
                  <tr key={t.id}>
                    <td className={t.canceled_at ? 'struck' : ''}>{t.code}</td>
                    <td>{t.account_name}</td>
                    <td><Badge status={t.type} /></td>
                    <td className="right num">{money(t.amount)}</td>
                    <td className="right num">{money(t.new_balance)}</td>
                    <td className="small">{t.remarks}</td>
                    <td className="small muted">{when(t.created_at)}</td>
                    <td>{cancelable(t) && <button className="btn danger sm" disabled={busy} onClick={() => cancelTx(t)}>Cancel</button>}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>

        <div className="card">
          <h3>Ledger</h3>
          <div className="table-wrap">
            <table>
              <thead>
                <tr><th>Date</th><th>Account</th><th>Transaction</th><th className="right">Debit</th><th className="right">Credit</th><th className="right">Balance</th></tr>
              </thead>
              <tbody>
                {ledger.length === 0 && <EmptyRow cols={6}>No ledger entries yet.</EmptyRow>}
                {ledger.map((l) => (
                  <tr key={l.id}>
                    <td className="small muted">{when(l.created_at)}</td>
                    <td>{l.account_name}</td>
                    <td>{l.transaction_code}</td>
                    <td className="right num">{Number(l.debit) ? money(l.debit) : '—'}</td>
                    <td className="right num">{Number(l.credit) ? money(l.credit) : '—'}</td>
                    <td className="right num"><b>{money(l.balance)}</b></td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      </div>
    </>
  );
}
