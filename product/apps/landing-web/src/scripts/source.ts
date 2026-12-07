// Where a visit came from, read from the address bar and document.referrer only (no cookie, no storage). Shared by the
// booking form (WebsiteUtm, refHost – booking-logic.ts re-exports these) and the visit counting module (track.ts), kept
// in its own small file so the counting module does not pull the form logic into pages without the form.

export interface Utm {
  source?: string;
  medium?: string;
  campaign?: string;
}

/**
 * UTM of the page URL (WebsiteUtm): lower case, characters outside [a-z0-9._-] → "-", at most 64, empty dropped.
 * Read from the address bar only – no cookie, no storage.
 */
export function utmOf(search: string): Utm {
  const q = new URLSearchParams(search);
  const out: Record<string, string> = {};
  for (const k of ['source', 'medium', 'campaign'] as const) {
    const v = (q.get(`utm_${k}`) ?? '')
      .toLowerCase()
      .replace(/[^a-z0-9._-]/g, '-')
      .slice(0, 64);
    if (v && /[a-z0-9]/.test(v)) out[k] = v;
  }
  return out;
}

/** Host of the referrer when it is another site (refHost), never a path or query; own site → undefined. */
export function refHostOf(referrer: string, ownHost: string): string | undefined {
  try {
    const host = new URL(referrer).hostname.toLowerCase();
    if (!host || host === ownHost.toLowerCase() || !/^[a-z0-9.-]{1,100}$/.test(host))
      return undefined;
    return host;
  } catch {
    return undefined;
  }
}
