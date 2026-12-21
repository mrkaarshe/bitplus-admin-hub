// Thin fetch wrapper around the Go API (/api/v1).

const KEY = 'bitplus_token';
let token = localStorage.getItem(KEY) ?? '';
let onUnauthorized = () => {};

export const hasToken = () => token !== '';

export function setToken(value: string) {
  token = value;
  if (value) localStorage.setItem(KEY, value);
  else localStorage.removeItem(KEY);
}

/** Called when a logged-in request comes back 401 (expired or revoked session). */
export function setUnauthorizedHandler(fn: () => void) {
  onUnauthorized = fn;
}

export async function api<T>(path: string, opts: { method?: string; body?: unknown } = {}): Promise<T> {
  const headers: Record<string, string> = {};
  if (token) headers.Authorization = 'Bearer ' + token;
  if (opts.body !== undefined) headers['Content-Type'] = 'application/json';

  let res: Response;
  try {
    res = await fetch('/api/v1' + path, {
      method: opts.method ?? 'GET',
      headers,
      body: opts.body === undefined ? undefined : JSON.stringify(opts.body),
    });
  } catch {
    throw new Error('Cannot reach the server. Check your connection.');
  }
  const json = await res.json().catch(() => ({}));
  if (res.status === 401 && token && !path.startsWith('/auth/')) {
    onUnauthorized();
    throw new Error('Session expired. Please log in again.');
  }
  if (!res.ok || !json.success) throw new Error(json.message || `Request failed (${res.status})`);
  return json.data as T;
}
