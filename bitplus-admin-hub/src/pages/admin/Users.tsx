import { api } from '../../api';
import { useApp } from '../../app-context';
import type { User } from '../../types';
import { Badge, loadState, PageHead, useAction, useLoad, when } from '../../ui';

export default function Users() {
  const { user: me } = useApp();
  const [run, busy] = useAction();
  const q = useLoad(() => api<User[]>('/admin/users'));
  if (!q.data) return loadState(q);

  const toggle = (u: User) =>
    run(async () => {
      await api(`/admin/users/${u.id}/enabled`, { method: 'PUT', body: { enabled: !u.enabled } });
      q.reload();
    });

  return (
    <>
      <PageHead title="User Data" sub={`${q.data.length} registered accounts. Customers sign up in the mobile app.`} />
      <div className="card table-wrap">
        <table>
          <thead>
            <tr><th>Name</th><th>Phone</th><th>Role</th><th>EVC</th><th>eDahab</th><th>USDT wallet</th><th>Joined</th><th>Status</th><th /></tr>
          </thead>
          <tbody>
            {q.data.map((u) => (
              <tr key={u.id}>
                <td><b>{u.full_name}</b></td>
                <td className="num">{u.phone}</td>
                <td>{u.role}</td>
                <td className="num small">{u.evc_number || '—'}</td>
                <td className="num small">{u.edahab_number || '—'}</td>
                <td className="small">{u.usdt_token || '—'}</td>
                <td className="small muted">{when(u.created_at)}</td>
                <td><Badge status={u.enabled ? 'Active' : 'Disabled'} /></td>
                <td>
                  {u.id !== me.id && (
                    <button className="btn ghost sm" disabled={busy} onClick={() => toggle(u)}>{u.enabled ? 'Disable' : 'Enable'}</button>
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </>
  );
}
