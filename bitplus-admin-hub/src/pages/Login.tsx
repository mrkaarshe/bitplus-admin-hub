import type { FormEvent } from 'react';
import { api } from '../api';
import type { User } from '../types';
import { fields, useAction } from '../ui';

type Session = { token: string; user: User };

export default function Login({ onSignIn }: { onSignIn: (token: string, user: User) => void }) {
  const [run, busy] = useAction();

  const submit = (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    const f = fields(e);
    run(async () => {
      const s = await api<Session>('/auth/login', { method: 'POST', body: { usr: f.phone, pwd: f.pin } });
      onSignIn(s.token, s.user);
    });
  };

  return (
    <div className="auth">
      <section className="auth-hero">
        <img src="/img/logo_icon.png" alt="BitPlus" />
        <div>
          <h1>BitPlus <span>admin hub</span></h1>
          <p>Verify payments, process USD ⇄ USDT exchanges and keep the books — everything the team needs in one place.</p>
          <ul className="auth-points">
            <li>Transactions and status history</li>
            <li>Accounts, deposits, withdrawals and ledger</li>
            <li>Rates, payment gateways and app config</li>
          </ul>
        </div>
        <small className="muted">© BitPlus Exchange</small>
      </section>
      <section className="auth-panel">
        <div className="auth-card">
          <h2>Staff sign in</h2>
          <p className="muted" style={{ margin: '4px 0 20px' }}>Customers use the BitPlus mobile app.</p>
          <form className="form" onSubmit={submit}>
            <label>Phone number <input name="phone" type="tel" inputMode="tel" autoComplete="username" placeholder="252 61 XXXXXXX" required /></label>
            <label>PIN <input name="pin" type="password" minLength={4} autoComplete="current-password" required /></label>
            <button className="btn block" disabled={busy}>Log in</button>
          </form>
        </div>
      </section>
    </div>
  );
}
