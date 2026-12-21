import { api } from '../../api';
import { useApp } from '../../app-context';
import LineChart, { type Point } from '../../components/LineChart';
import TxTable from '../../components/TxTable';
import type { Stats, Tx, User } from '../../types';
import { loadState, money, PageHead, useLoad, when } from '../../ui';

interface Charts {
  transactions: Point[];
  broker_profit: Point[];
  customers: Point[];
}

function Stat({ value, label, hot }: { value: string | number; label: string; hot?: boolean }) {
  return <div className={'stat' + (hot ? ' hot' : '')}><b>{value}</b><span>{label}</span></div>;
}

export default function Dashboard() {
  const { version } = useApp();
  const q = useLoad(
    () => Promise.all([api<Stats>('/admin/stats'), api<Charts>('/admin/charts'), api<Tx[]>('/admin/transactions'), api<User[]>('/admin/users')]),
    [version],
  );
  if (!q.data) return loadState(q);
  const [s, charts, recent, users] = q.data;
  const customers = users.filter((u) => u.role === 'customer').slice(0, 6);
  return (
    <>
      <PageHead title="BitPlus Dashboard" sub="Exchange activity at a glance." />
      <div className="stack">
        <div className="stats">
          <Stat value={s.payment_verification} label="Awaiting verification" hot />
          <Stat value={s.total_transactions} label="Total transactions" />
          <Stat value={s.completed} label="Completed transactions" />
          <Stat value={s.pending} label="Pending transactions" />
          <Stat value={s.processing} label="Processing transactions" />
          <Stat value={s.total_users} label="Total users" />
        </div>
        <div className="stats">
          <Stat value={s.total_accounts} label="Total accounts" />
          <Stat value={money(s.total_exchanged)} label="Total exchanged" />
          <Stat value={money(s.service_fees)} label="Fee income (after broker)" />
          <Stat value={money(s.broker_profit)} label="Broker profit" />
        </div>
        <div className="grid-3">
          <LineChart title="Bit transactions" sub="per day, last 7 days" points={charts.transactions} integer />
          <LineChart title="Broker profit" sub="per week, last 5 weeks" points={charts.broker_profit} format={money} />
          <LineChart title="New customers" sub="per day, last 30 days" points={charts.customers} integer />
        </div>
        <div className="grid-2">
          <div className="card table-wrap">
            <h3>Latest transactions</h3>
            <TxTable list={recent.slice(0, 6)} />
          </div>
          <div className="card table-wrap">
            <h3>Latest customers</h3>
            <table>
              <tbody>
                {customers.length === 0 && <tr><td className="empty">No customers yet.</td></tr>}
                {customers.map((u) => (
                  <tr key={u.id}>
                    <td><b>{u.full_name}</b><div className="small muted">{u.phone}</div></td>
                    <td className="small muted right">{when(u.created_at)}</td>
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
