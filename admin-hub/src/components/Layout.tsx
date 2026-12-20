import { useCallback, useMemo, useState } from 'react';
import { NavLink, Outlet } from 'react-router-dom';
import { AppContext, type AppState } from '../app-context';
import type { User } from '../types';
import TxModal from './TxModal';

// Mirrors the Frappe workspace: dashboard first, then one entry per group of doctypes.
const NAV = [
  ['/', 'Dashboard'],
  ['/transactions', 'Bit Transactions'],
  ['/accounts', 'Accounts'],
  ['/settings', 'Rates & config'],
  ['/users', 'User Data'],
  ['/notifications', 'Notifications'],
] as const;

interface Props {
  user: User;
  setUser: (u: User) => void;
  signOut: () => void;
}

export default function Layout({ user, setUser, signOut }: Props) {
  const [txId, setTxId] = useState<number | null>(null);
  const [version, setVersion] = useState(0);
  const bump = useCallback(() => setVersion((n) => n + 1), []);
  const ctx = useMemo<AppState>(
    () => ({ user, setUser, signOut, openTx: setTxId, version, bump }),
    [user, setUser, signOut, version, bump],
  );

  return (
    <AppContext.Provider value={ctx}>
      <header className="topbar">
        <div className="topbar-in">
          <img src="/img/logo_icon.png" alt="BitPlus" />
          <span className="hub-tag">Admin hub</span>
          <nav className="nav">
            {NAV.map(([to, label]) => (
              <NavLink key={to} to={to} end={to === '/'} className={({ isActive }) => (isActive ? 'on' : '')}>
                {label}
              </NavLink>
            ))}
          </nav>
          <div className="who">
            <b>{user.full_name}</b>
            <small>Administrator</small>
          </div>
          <button className="link" onClick={signOut}>Log out</button>
        </div>
      </header>
      <main>
        <Outlet />
      </main>
      {txId !== null && <TxModal id={txId} onClose={() => setTxId(null)} />}
    </AppContext.Provider>
  );
}
