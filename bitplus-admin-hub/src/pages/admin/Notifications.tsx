import type { FormEvent } from 'react';
import { api } from '../../api';
import { useApp } from '../../app-context';
import type { Notice, User } from '../../types';
import { EmptyRow, fields, loadState, PageHead, useAction, useLoad, useToast, when } from '../../ui';

/** Bit Notification: messages sent to customers' phones, plus a form to send one. */
export default function Notifications() {
  const { openTx, version } = useApp();
  const toast = useToast();
  const [run, busy] = useAction();
  const q = useLoad(() => Promise.all([api<Notice[]>('/admin/notifications'), api<User[]>('/admin/users')]), [version]);
  if (!q.data) return loadState(q);
  const [list, users] = q.data;
  const customers = users.filter((u) => u.role === 'customer');

  const send = (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    const form = e.currentTarget;
    const f = fields(e);
    run(async () => {
      await api('/admin/notifications', { method: 'POST', body: { user_id: Number(f.user_id), title: f.title, body: f.body } });
      toast('Notification sent');
      form.reset();
      q.reload();
    });
  };

  return (
    <>
      <PageHead title="Notifications" sub="Messages delivered to customers in the mobile app." />
      <div className="stack">
        <form className="card form" onSubmit={send}>
          <h3>Send a notification</h3>
          <div className="cols">
            <label>Customer
              <select name="user_id" required defaultValue="">
                <option value="" disabled>Select a customer…</option>
                {customers.map((u) => <option key={u.id} value={u.id}>{u.full_name} · {u.phone}</option>)}
              </select>
            </label>
            <label>Title <input name="title" required /></label>
          </div>
          <label>Text <textarea name="body" rows={2} required /></label>
          <div><button className="btn" disabled={busy}>Send notification</button></div>
        </form>
        <div className="card table-wrap">
          <table>
            <thead>
              <tr><th>Sent</th><th>Customer</th><th>Title</th><th>Text</th><th>Read</th><th /></tr>
            </thead>
            <tbody>
              {list.length === 0 && <EmptyRow cols={6}>No notifications yet.</EmptyRow>}
              {list.map((n) => (
                <tr key={n.id}>
                  <td className="small muted">{when(n.created_at)}</td>
                  <td>{n.full_name}<div className="small muted">{n.phone}</div></td>
                  <td><b>{n.title}</b></td>
                  <td className="small">{n.body}</td>
                  <td>{n.seen ? 'Yes' : 'No'}</td>
                  <td>{n.transaction_id !== null && <button className="btn ghost sm" onClick={() => openTx(n.transaction_id!)}>Transaction</button>}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>
    </>
  );
}
