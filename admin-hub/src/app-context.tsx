// Session state plus the two app-wide UI hooks pages need: opening the
// transaction dialog and knowing when data changed elsewhere (`version`).
import { createContext, useContext } from 'react';
import type { User } from './types';

export interface AppState {
  user: User;
  setUser: (u: User) => void;
  signOut: () => void;
  /** Opens the transaction detail dialog. */
  openTx: (id: number) => void;
  /** Increments whenever a transaction changes; use it as a useLoad dependency. */
  version: number;
  bump: () => void;
}

export const AppContext = createContext<AppState | null>(null);

export function useApp(): AppState {
  const ctx = useContext(AppContext);
  if (!ctx) throw new Error('useApp must be used inside <Layout>');
  return ctx;
}
