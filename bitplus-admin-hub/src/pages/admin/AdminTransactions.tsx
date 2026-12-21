import { useState } from 'react';
import { api } from '../../api';
import { useApp } from '../../app-context';
import TxTable from '../../components/TxTable';
import type { Tx } from '../../types';
import { loadState, PageHead, useLoad } from '../../ui';

const STATUSES = ['', 'Pending', 'Payment Verification', 'Processing', 'Completed', 'Canceled', 'Failed'];

export default function AdminTransactions() {
  const { version } = useApp();
  const [status, setStatus] = useState('');
  const q = useLoad(() => api<Tx[]>('/admin/transactions?status=' + encodeURIComponent(status)), [status, version]);
  return (
    <>
      <PageHead title="Transactions" sub="Open a transaction to verify, process or complete it.">
        <label>Status
          <select value={status} onChange={(e) => setStatus(e.target.value)}>
            {STATUSES.map((s) => <option key={s} value={s}>{s || 'All'}</option>)}
          </select>
        </label>
      </PageHead>
      {q.data ? <div className="card table-wrap"><TxTable list={q.data} /></div> : loadState(q)}
    </>
  );
}
