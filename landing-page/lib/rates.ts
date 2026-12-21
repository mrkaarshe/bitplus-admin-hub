export type Rates = Record<string, number>;

/** Current fee in percent, by the currency received. Empty when the backend is unreachable. */
export async function loadRates(backendUrl: string): Promise<Rates> {
  try {
    const res = await fetch(`${backendUrl}/api/v1/rates`, {
      next: { revalidate: 60 },
      signal: AbortSignal.timeout(3000),
    });
    const { data } = (await res.json()) as { data: { currency: string; rate: string }[] };
    return Object.fromEntries(data.map((r) => [r.currency, Number(r.rate)]));
  } catch {
    return {};
  }
}
