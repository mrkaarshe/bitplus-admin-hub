// Small shared building blocks: formatting, toasts, data loading, async actions.
import { createContext, useCallback, useContext, useEffect, useState, type FormEvent, type ReactNode } from 'react';
import type { Currency } from './types';

export const money = (v: string | number) =>
  Number(v || 0).toLocaleString('en-US', { minimumFractionDigits: 2, maximumFractionDigits: 2 });

export const when = (v: string) => new Date(v).toLocaleString(undefined, { dateStyle: 'medium', timeStyle: 'short' });

/**
 * Fills in a gateway dial script. "$" is the amount placeholder used by scripts
 * carried over from the Frappe app. The mobile app applies the same rule.
 */
export const dialScript = (script: string, amount: number, number: string) =>
  script
    .replaceAll(/\{amount\}|\$/g, Number.isInteger(amount) ? String(amount) : amount.toFixed(2))
    .replaceAll('{number}', number);

export const other = (c: Currency): Currency => (c === 'USD' ? 'USDT' : 'USD');

/** Reads a submitted form's fields as a plain object. */
export const fields = (e: FormEvent<HTMLFormElement>) =>
  Object.fromEntries(new FormData(e.currentTarget).entries()) as Record<string, string>;

export function Badge({ status }: { status: string }) {
  return <span className={'badge ' + status.replace(/ /g, '-')}>{status}</span>;
}

export function PageHead({ title, sub, children }: { title: string; sub: ReactNode; children?: ReactNode }) {
  return (
    <div className="page-head row between">
      <div>
        <h2>{title}</h2>
        <p>{sub}</p>
      </div>
      {children}
    </div>
  );
}

export function EmptyRow({ cols, children }: { cols: number; children: ReactNode }) {
  return (
    <tr>
      <td colSpan={cols} className="empty">{children}</td>
    </tr>
  );
}

// ---------- toasts ----------

type Toast = { id: number; text: string; bad: boolean };
const ToastContext = createContext<(text: string, bad?: boolean) => void>(() => {});
export const useToast = () => useContext(ToastContext);

export function ToastProvider({ children }: { children: ReactNode }) {
  const [toasts, setToasts] = useState<Toast[]>([]);
  const toast = useCallback((text: string, bad = false) => {
    const id = Date.now() + Math.random();
    setToasts((list) => [...list, { id, text, bad }]);
    setTimeout(() => setToasts((list) => list.filter((t) => t.id !== id)), 4500);
  }, []);
  return (
    <ToastContext.Provider value={toast}>
      {children}
      <div className="toasts" aria-live="polite">
        {toasts.map((t) => (
          <div key={t.id} className={'toast' + (t.bad ? ' bad' : '')}>{t.text}</div>
        ))}
      </div>
    </ToastContext.Provider>
  );
}

// ---------- data loading ----------

/**
 * Runs `load` whenever `deps` change or reload() is called. The previous data
 * stays visible while a reload is in flight, so lists do not flicker.
 */
export function useLoad<T>(load: () => Promise<T>, deps: unknown[] = []) {
  const [state, setState] = useState<{ data?: T; error?: string }>({});
  const [tick, setTick] = useState(0);
  useEffect(() => {
    let live = true;
    load().then(
      (data) => live && setState({ data }),
      (err: Error) => live && setState({ error: err.message }),
    );
    return () => {
      live = false;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [...deps, tick]);
  return { ...state, reload: useCallback(() => setTick((n) => n + 1), []) };
}

/** Renders the loading / error placeholder for a useLoad result, or nothing when data is ready. */
export function loadState(q: { data?: unknown; error?: string }): ReactNode {
  if (q.error) return <div className="card empty">{q.error}</div>;
  if (q.data === undefined) return <p className="muted">Loading…</p>;
  return null;
}

/** Wraps an async action: reports failures as a toast and exposes `busy` to disable the button. */
export function useAction() {
  const toast = useToast();
  const [busy, setBusy] = useState(false);
  const run = useCallback(
    async (fn: () => Promise<unknown>) => {
      setBusy(true);
      try {
        await fn();
      } catch (err) {
        toast((err as Error).message, true);
      } finally {
        setBusy(false);
      }
    },
    [toast],
  );
  return [run, busy] as const;
}
