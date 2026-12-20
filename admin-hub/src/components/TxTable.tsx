import { useApp } from '../app-context';
import type { Tx } from '../types';
import { Badge, EmptyRow, money, when } from '../ui';

/** List of exchange transactions; a row opens the detail dialog. */
export default function TxTable({ list }: { list: Tx[] }) {
  const { openTx } = useApp();
  return (
    <table>
      <thead>
        <tr>
          <th>Reference</th>
          <th>Customer</th>
          <th>Direction</th>
          <th className="right">Sent</th>
          <th className="right">Receives</th>
          <th>Status</th>
          <th>Date</th>
        </tr>
      </thead>
      <tbody>
        {list.length === 0 && <EmptyRow cols={7}>No transactions yet.</EmptyRow>}
        {list.map((t) => (
          <tr
            key={t.id}
            className="click"
            tabIndex={0}
            onClick={() => openTx(t.id)}
            onKeyDown={(e) => e.key === 'Enter' && openTx(t.id)}
          >
            <td><b>{t.code}</b></td>
            <td>
              {t.full_name}
              <div className="small muted">{t.number}</div>
            </td>
            <td>{t.from_exchange} → {t.to_exchange}</td>
            <td className="right num">{money(t.amount)}</td>
            <td className="right num">{money(t.balance)}</td>
            <td><Badge status={t.exchange_status} /></td>
            <td className="small muted">{when(t.created_at)}</td>
          </tr>
        ))}
      </tbody>
    </table>
  );
}
