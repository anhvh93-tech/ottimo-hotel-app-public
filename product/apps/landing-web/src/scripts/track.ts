// Anonymous visit counting C+ (FB-INV-014, ESC-034 = C; DATA-spec A1–A6, SEC FB-R3-SEC-DATA-03/04, FB-R5-SEC-DATA-07).
// One empty POST per counted action to the same origin: /e/1/<event>/<pos>/<lang>/<src>/<dev> – five constants from
// lib/track-allowlist.json, nothing else (no query, no body, no header of our own, no id, no time, no URL, no
// referrer host, no raw UTM). Caddy answers 204; while LANDING_EVENTS is off (default) it logs nothing (OPS).
//
// Invariants (SEC FB-R3-SEC-DATA-04, tested in track.test.ts and by the dist checks):
//  (a) no cookie, no localStorage / sessionStorage / IndexedDB: the de-duplication lives in this page load's memory;
//  (b) only pairs listed in the allowlist are sent – an unknown position sends nothing;
//  (c) groups only: `src` is a group name computed in the browser, never the host or the UTM value;
//  (d) nothing is sent when Global Privacy Control is on or the browser is automated (navigator.webdriver);
//  (e) there is no other switch: no parameter, environment variable or window.* key turns sending on or off
//      (SEC FB-R5-SEC-DATA-07). The module only exists in builds that publish the privacy notice with the counting
//      sentence (lib/booking-request.ts VISIT_COUNTING) – never in the booking-form review build.
// "A visit" = a page load: reloading the page counts again. Lost signals (offline, closed tab) are not retried.
import { devs, events, langs, srcs, version } from '../lib/track-allowlist.json';
import { refHostOf, utmOf } from './source';
import { primaryLang } from './lang';

export type Src = 'google' | 'facebook' | 'zalo' | 'instagram' | 'qr' | 'other' | 'direct' | 'self';
export type Dev = 'm' | 'd';

const EVENTS: Record<string, readonly string[]> = events;
/** Same 768 px break as the CSS (phone bar, header) – DATA-spec A4. */
export const PHONE_QUERY = '(max-width: 767.98px)';
/** A repeated tap on the same event:pos within this window is the same tap (double click, DATA-spec A5). */
export const REPEAT_MS = 1000;
/** A section counts once it fills 35 % of the viewport height or shows half of itself (DATA-spec A3 row 2). */
export const SECTION_VIEWPORT_SHARE = 0.35;
export const SECTION_SELF_SHARE = 0.5;

export function isPair(event: string, pos: string): boolean {
  return Object.prototype.hasOwnProperty.call(EVENTS, event) && EVENTS[event]!.includes(pos);
}

/** The path of one signal, or null when any segment is outside the allowlist (then nothing is sent). */
export function eventPath(
  event: string,
  pos: string,
  lang: string,
  src: string,
  dev: string,
): string | null {
  if (!isPair(event, pos) || !langs.includes(lang) || !srcs.includes(src) || !devs.includes(dev))
    return null;
  return `/e/${version}/${event}/${pos}/${lang}/${src}/${dev}`;
}

const hostIs = (host: string, domain: string) => host === domain || host.endsWith(`.${domain}`);

/**
 * Source group of this page load (DATA-spec A4; branch for branch the api's `subSourceOf`, so web counts compare with
 * reservation.direct_sub_source): utm_medium=qr → qr; utm_source mapped; else the referrer host – OTTIMO's own
 * host (or www.) → self, a known site → its group, another → other; no UTM and no referrer → direct.
 */
export function sourceGroupOf(search: string, referrer: string, ownHost: string): Src {
  const utm = utmOf(search);
  if (utm.medium === 'qr') return 'qr';
  const source = utm.source;
  if (source) {
    if (['facebook', 'fb', 'm.facebook.com', 'l.facebook.com'].includes(source)) return 'facebook';
    if (['instagram', 'ig'].includes(source)) return 'instagram';
    if (source === 'google') return 'google';
    if (source === 'zalo') return 'zalo';
    return 'other';
  }
  let host = '';
  try {
    host = new URL(referrer).hostname.toLowerCase();
  } catch {
    host = '';
  }
  if (!host) return 'direct';
  const own = ownHost.toLowerCase().replace(/^www\./, '');
  if (own && hostIs(host.replace(/^www\./, ''), own)) return 'self';
  const ref = refHostOf(referrer, ownHost);
  if (!ref) return 'direct';
  if (['facebook.com', 'fb.com', 'fb.me', 'messenger.com'].some((d) => hostIs(ref, d)))
    return 'facebook';
  if (hostIs(ref, 'instagram.com')) return 'instagram';
  if (/(^|\.)google\.[a-z.]{2,}$/.test(ref)) return 'google';
  if (hostIs(ref, 'zalo.me') || hostIs(ref, 'zalo.vn')) return 'zalo';
  return 'other';
}

/** Device group from the viewport width only, measured once per load (no User-Agent, no screen.*). */
export function deviceOf(matchMedia: (query: string) => { matches: boolean }): Dev {
  return matchMedia(PHONE_QUERY).matches ? 'm' : 'd';
}

/** Global Privacy Control on, or an automated browser → send nothing at all. */
export function blocked(nav: { globalPrivacyControl?: unknown; webdriver?: unknown }): boolean {
  return nav.globalPrivacyControl === true || nav.webdriver === true;
}

type BeaconNav = { sendBeacon?: (url: string) => boolean };
type FetchFn = (url: string, init: RequestInit) => Promise<unknown>;

/** sendBeacon(url) with no data (empty POST); else fetch keepalive without credentials or body; else nothing. */
export function beacon(path: string, nav: BeaconNav, fetchFn?: FetchFn): void {
  try {
    if (typeof nav.sendBeacon === 'function') {
      nav.sendBeacon(path);
      return;
    }
    if (typeof fetchFn === 'function')
      void fetchFn(path, {
        method: 'POST',
        keepalive: true,
        credentials: 'omit',
        cache: 'no-store',
      }).catch(() => undefined);
  } catch {
    // never break the page for a lost count
  }
}

export interface Tracker {
  /** At most once per page load per event:pos (pv, sec, faq, gallery, form_start). */
  once(event: string, pos: string): boolean;
  /** Every tap, except a repeat of the same event:pos within REPEAT_MS. */
  tap(event: string, pos: string): boolean;
}

export function createTracker(ctx: {
  lang: string;
  src: string;
  dev: string;
  now: () => number;
  send: (path: string) => void;
}): Tracker {
  const sent = new Set<string>();
  const lastTap = new Map<string, number>();
  const path = (event: string, pos: string) => eventPath(event, pos, ctx.lang, ctx.src, ctx.dev);
  return {
    once(event, pos) {
      const key = `${event}:${pos}`;
      const p = path(event, pos);
      if (!p || sent.has(key)) return false;
      sent.add(key);
      ctx.send(p);
      return true;
    },
    tap(event, pos) {
      const key = `${event}:${pos}`;
      const p = path(event, pos);
      if (!p) return false;
      const t = ctx.now();
      const prev = lastTap.get(key);
      if (prev !== undefined && t - prev < REPEAT_MS) return false;
      lastTap.set(key, t);
      ctx.send(p);
      return true;
    },
  };
}

/** Runs `fn` once, the first time the page is visible and not prerendering (a tab opened in the background waits). */
export function whenShown(doc: Document, fn: () => void): void {
  let done = false;
  const go = () => {
    const prerendering = (doc as Document & { prerendering?: boolean }).prerendering === true;
    if (done || prerendering || doc.visibilityState !== 'visible') return;
    done = true;
    doc.removeEventListener('visibilitychange', go);
    doc.removeEventListener('prerenderingchange', go);
    fn();
  };
  doc.addEventListener('visibilitychange', go);
  doc.addEventListener('prerenderingchange', go);
  go();
}

const THRESHOLDS = Array.from({ length: 21 }, (_, i) => i / 20);

/** Wires the page: pv, sections, FAQ, gallery, form start and the delegated taps on [data-track]. */
export function startTracking(win: Window & typeof globalThis = window): Tracker | null {
  const doc = win.document;
  if (blocked(win.navigator)) return null;
  const lang = primaryLang(doc.documentElement.lang);
  const t = createTracker({
    lang,
    src: sourceGroupOf(win.location.search, doc.referrer, win.location.hostname),
    dev: deviceOf((q) => win.matchMedia(q)),
    now: () => Date.now(),
    send: (p) =>
      beacon(p, win.navigator, typeof win.fetch === 'function' ? win.fetch.bind(win) : undefined),
  });

  // Taps: capture phase, so a handler that stops propagation further down cannot hide a tap.
  doc.addEventListener(
    'click',
    (e) => {
      const el = e.target instanceof win.Element ? e.target : null;
      if (!el) return;
      const tracked = el.closest<HTMLElement>('[data-track]');
      if (tracked) {
        const [event = '', pos = ''] = (tracked.dataset.track ?? '').split(':');
        t.tap(event, pos);
        return;
      }
      const room = el.closest<HTMLElement>('a[data-room]');
      if (room) {
        t.tap('room', room.dataset.room ?? '');
        return;
      }
      const gallery = el.closest<HTMLElement>('[data-gallery-open]');
      if (gallery) t.once('gallery', (gallery.dataset.galleryOpen ?? '').replace(/^gal-/, ''));
    },
    true,
  );

  // FAQ: the n-th question of #faq (same order in every language), opened by a tap or by a #faq-… link.
  const faq = [...doc.querySelectorAll<HTMLDetailsElement>('#faq details')];
  const onFaq = (d: unknown) => {
    const i = faq.indexOf(d as HTMLDetailsElement);
    if (i >= 0 && faq[i]!.open) t.once('faq', `q${i + 1}`);
  };
  doc.addEventListener('toggle', (e) => onFaq(e.target), true);

  // First touch of the request form (the moment booking-form.ts asks for its form token). No field is read.
  doc.getElementById('bk-form')?.addEventListener('focusin', () => t.once('form_start', 'book'), {
    once: true,
  });

  const page = doc.body.dataset.trackPage ?? '';
  whenShown(doc, () => {
    t.once('pv', page);
    faq.forEach(onFaq); // opened by a #faq-… link before this module ran
    if (!('IntersectionObserver' in win)) return;
    const io = new win.IntersectionObserver(
      (entries) => {
        for (const e of entries) {
          if (!e.isIntersecting) continue;
          const vh = e.rootBounds?.height || win.innerHeight;
          if (
            e.intersectionRatio >= SECTION_SELF_SHARE ||
            e.intersectionRect.height >= SECTION_VIEWPORT_SHARE * vh
          ) {
            t.once('sec', e.target.id);
            io.unobserve(e.target);
          }
        }
      },
      { threshold: THRESHOLDS },
    );
    for (const id of EVENTS.sec ?? []) {
      const s = doc.getElementById(id);
      if (s && s.tagName === 'SECTION') io.observe(s);
    }
  });
  return t;
}
