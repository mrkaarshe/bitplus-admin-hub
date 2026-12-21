import { useCallback, useEffect, useState } from 'react';
import { Navigate, Route, Routes, useNavigate } from 'react-router-dom';
import { api, hasToken, setToken, setUnauthorizedHandler } from './api';
import type { User } from './types';
import Layout from './components/Layout';
import Login from './pages/Login';
import Dashboard from './pages/admin/Dashboard';
import AdminTransactions from './pages/admin/AdminTransactions';
import Accounts from './pages/admin/Accounts';
import Settings from './pages/admin/Settings';
import Users from './pages/admin/Users';
import Notifications from './pages/admin/Notifications';
import { useToast } from './ui';

export default function App() {
  const [user, setUser] = useState<User | null>(null);
  const [booting, setBooting] = useState(hasToken());
  const toast = useToast();

  const signOut = useCallback(() => {
    setToken('');
    setUser(null);
  }, []);

  const navigate = useNavigate();
  const signIn = useCallback(
    (token: string, u: User) => {
      // The hub is for staff only; customers use the mobile app.
      if (u.role !== 'admin') {
        toast('This hub is for BitPlus staff. Please use the mobile app.', true);
        return;
      }
      setToken(token);
      setUser(u);
      navigate('/', { replace: true }); // start on the home page of the new user's role
    },
    [navigate, toast],
  );

  // Restore the session from a stored token on first load.
  useEffect(() => {
    setUnauthorizedHandler(signOut);
    if (!hasToken()) return;
    api<User>('/me')
      .then((u) => (u.role === 'admin' ? setUser(u) : setToken('')), () => setToken(''))
      .finally(() => setBooting(false));
  }, [signOut]);

  if (booting) return null;
  if (!user) return <Login onSignIn={signIn} />;

  return (
    <Routes>
      <Route element={<Layout user={user} setUser={setUser} signOut={signOut} />}>
        <Route index element={<Dashboard />} />
        <Route path="transactions" element={<AdminTransactions />} />
        <Route path="accounts" element={<Accounts />} />
        <Route path="settings" element={<Settings />} />
        <Route path="users" element={<Users />} />
        <Route path="notifications" element={<Notifications />} />
        <Route path="*" element={<Navigate to="/" replace />} />
      </Route>
    </Routes>
  );
}
