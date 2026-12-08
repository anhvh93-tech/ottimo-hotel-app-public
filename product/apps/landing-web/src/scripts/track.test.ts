// @vitest-environment jsdom
// Visit counting C+ (FB-INV-014, DATA-spec E1 tests; SEC FB-R3-SEC-DATA-04, FB-R5-SEC-DATA-04/07): allowlist = Caddy
// regex, path builder, source groups (the cases of the api's subSourceOf test + self), device, GPC/webdriver, beacon
// transport, de-duplication, the page wiring, and the approved counting copy in 5 languages.
import { existsSync, readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { BANNED } from '../../scripts/dist-checks.mjs';
import { caddyTrackRegexes, checkCaddyfile, trackRegex } from '../../scripts/track-regex.mjs';
import { COPY } from '../content';
import { COOKIE_WORD, COUNTING_FOOTER, COUNTING_SENTENCE } from '../content/counting.fixture';
import { PRIVACY_NOTICE } from '../content/privacy';
import { LANGS } from '../lib/i18n';
import allow from '../lib/track-allowlist.json';
import {
  REPEAT_MS,
  beacon,
  blocked,
  createTracker,
  deviceOf,
  eventPath,
  isPair,
  sourceGroupOf,
  startTracking,
} from './track';

/** DATA-spec A2, verbatim. */
const SPEC_REGEX =
  '^/e/1/(pv|sec|plan|room|gallery|zalo|call|whatsapp|telegram|viber|email|facebook|map|addr|lang|faq|form_start)/(home|privacy|notfound|why|rooms|amenities|location|book|faq|contact|hero|header|menu|sticky|footer|suggest|standard-studio-city-view|standard-studio-garden-view|premium-one-bedroom-1|signature-two-bedrooms|q[1-9]|q1[0-2])/(en|vi|ko|zh|ru)/(google|facebook|zalo|instagram|qr|other|direct|self)/(m|d)$';
const RE = new RegExp(SPEC_REGEX);
const EVENTS = allow.events as Record<string, string[]>;

describe('track-allowlist.json – single source (DATA-spec A2/A3, SEC FB-04 (e))', () => {
  it('generates exactly the regex of DATA-spec A2', () => {
    expect(trackRegex(allow)).toBe(SPEC_REGEX);
  });
  it('17 event names in 15 groups; positions = union of the event lists, no duplicate', () => {
    expect(Object.keys(EVENTS)).toHaveLength(17);
    expect(new Set(allow.positions).size).toBe(allow.positions.length);
    expect([...new Set(Object.values(EVENTS).flat())].sort()).toEqual([...allow.positions].sort());
  });
  it('room and gallery slugs = rooms.items[].slug of every language (same order)', () => {
    for (const l of LANGS)
      expect(
        COPY[l].rooms.items.map((r) => r.slug),
        l,
      ).toEqual(EVENTS.room);
    expect(EVENTS.gallery).toEqual(EVENTS.room);
  });
  it('FAQ: same question ids in every language, at most 12 (q1…q12)', () => {
    const ids = COPY.en.faq.items.map((x) => x.id);
    for (const l of LANGS)
      expect(
        COPY[l].faq.items.map((x) => x.id),
        l,
      ).toEqual(ids);
    expect(ids.length).toBeLessThanOrEqual(12);
  });
  it('langs = the published languages; refuses a value that is not a lower-case constant', () => {
    expect(allow.langs).toEqual([...LANGS]);
    expect(() => trackRegex({ ...allow, langs: ['en', 'E N'] })).toThrow();
    expect(() => trackRegex({ ...allow, version: 2 })).toThrow();
  });
  // vitest runs in apps/landing-web (jsdom: import.meta.url is not a file URL)
  const caddyfile = resolve(process.cwd(), '../../infra/caddy/Caddyfile.landing');
  const caddy = existsSync(caddyfile) ? readFileSync(caddyfile, 'utf8') : '';
  // The /e/ route is in Caddyfile.landing (OPS, DATA-spec E2 task 1): never skipped – a missing or differing route
  // fails here (SEC FB-R5-SEC-FELP-01). OPS runs the same check in infra/ci/check-caddy-landing.sh
  // (`node scripts/track-regex.mjs --check …`) and deploy-landing.sh checks the Caddyfile mounted on the server.
  it('Caddyfile.landing has the route regex, equal to the generated regex', () => {
    expect(caddyTrackRegexes(caddy).length).toBeGreaterThan(0);
    expect(checkCaddyfile(caddy, trackRegex(allow))).toEqual([]);
  });
  it('--check finds a differing or missing regex', () => {
    expect(checkCaddyfile('path_regexp event `' + SPEC_REGEX + '`', SPEC_REGEX)).toEqual([]);
    expect(
      checkCaddyfile('path_regexp event "' + SPEC_REGEX.replace('|self', '') + '"', SPEC_REGEX),
    ).toHaveLength(1);
    expect(checkCaddyfile('nothing here', SPEC_REGEX)).toHaveLength(1);
  });
});

describe('eventPath – only allowlisted pairs and constants (AC1)', () => {
  it('every pair × every lang/src/dev matches the regex', () => {
    let n = 0;
    for (const [event, positions] of Object.entries(EVENTS))
      for (const pos of positions)
        for (const lang of allow.langs)
          for (const src of allow.srcs)
            for (const dev of allow.devs) {
              const p = eventPath(event, pos, lang, src, dev);
              expect(p).toBe(`/e/1/${event}/${pos}/${lang}/${src}/${dev}`);
              expect(RE.test(p!)).toBe(true);
              n++;
            }
    expect(n).toBeGreaterThan(1000);
  });
  it.each([
    ['pv', 'rooms', 'en', 'direct', 'd'], // segment valid, pair not
    ['sec', 'hero', 'en', 'direct', 'd'], // hero is not a section event
    ['zalo', 'menu', 'en', 'direct', 'd'],
    ['plan', 'na', 'en', 'direct', 'd'], // no `na`
    ['pv', 'home', 'zh-hans', 'direct', 'd'],
    ['pv', 'home', 'en', 'm.facebook.com', 'd'],
    ['pv', 'home', 'en', 'direct', 't'],
    ['pv', 'home/../x', 'en', 'direct', 'd'],
    ['constructor', 'home', 'en', 'direct', 'd'],
    ['faq', 'q13', 'en', 'direct', 'd'],
    ['gallery', 'gal-premium-one-bedroom-1', 'en', 'direct', 'd'],
  ])('%s/%s/%s/%s/%s → nothing', (...seg) => {
    expect(eventPath(...seg)).toBeNull();
  });
  it('isPair ignores prototype keys', () => {
    expect(isPair('__proto__', 'home')).toBe(false);
    expect(isPair('toString', 'home')).toBe(false);
  });
});

describe('sourceGroupOf – DATA-spec A4 = api subSourceOf (null → self/direct)', () => {
  const own = 'ottimo.example.invalid';
  const q = (o: Record<string, string>) => `?${new URLSearchParams(o)}`;
  it.each([
    // the cases of services/api/test/be-d-r3-s1-units.test.ts (BR-911 sub-source)
    [q({ utm_source: 'facebook', utm_medium: 'social' }), '', 'facebook'],
    [q({ utm_source: 'facebook' }), 'https://l.facebook.com/', 'facebook'],
    ['', 'https://www.google.com/', 'google'],
    [q({ utm_source: 'google', utm_medium: 'gbp' }), '', 'google'],
    [q({ utm_source: 'instagram' }), '', 'instagram'],
    ['', 'https://l.facebook.com/', 'facebook'],
    [q({ utm_source: 'zalo' }), 'https://l.facebook.com/', 'zalo'],
    ['', 'https://www.tripadvisor.com/', 'other'],
    ['', '', 'direct'],
    ['', 'https://www.ottimo.example.invalid/', 'self'],
    [q({ utm_source: 'print', utm_medium: 'qr' }), '', 'qr'],
    // more of A4
    [q({ utm_source: 'Facebook' }), '', 'facebook'],
    [q({ utm_source: 'FB' }), '', 'facebook'],
    [q({ utm_source: 'm.facebook.com' }), '', 'facebook'],
    [q({ utm_source: 'ig' }), 'https://www.google.com/', 'instagram'],
    [q({ utm_source: 'newsletter' }), '', 'other'],
    [q({ utm_medium: 'QR' }), 'https://www.google.com/', 'qr'],
    [q({ utm_medium: 'cpc' }), 'https://www.google.com.vn/', 'google'],
    [q({ utm_source: '   ' }), 'https://zalo.me/', 'zalo'],
    ['', 'https://ottimo.example.invalid/vi/', 'self'],
    ['', 'https://staging.ottimo.example.invalid/', 'self'],
    ['', 'https://m.facebook.com/', 'facebook'],
    ['', 'https://www.messenger.com/', 'facebook'],
    ['', 'https://fb.me/', 'facebook'],
    ['', 'https://www.instagram.com/', 'instagram'],
    ['', 'https://chat.zalo.me/', 'zalo'],
    ['', 'https://id.zalo.vn/', 'zalo'],
    ['', 'https://notgoogle.com/', 'other'],
    // same as the api regex (^|\.)google\.[a-z.]{2,}$: any google.<x> host counts as google (parity, not a filter)
    ['', 'https://google.evil.example/', 'google'],
    ['', 'not a url', 'direct'],
    ['', `https://${'a'.repeat(120)}.com/`, 'direct'],
    ['?gclid=abc&fbclid=x', '', 'direct'],
  ])('search %s referrer %s → %s', (search, referrer, want) => {
    expect(sourceGroupOf(search, referrer, own)).toBe(want);
  });
});

describe('deviceOf, blocked, beacon', () => {
  it('device from the 768 px break only', () => {
    const mm = (m: boolean) => (query: string) => {
      expect(query).toBe('(max-width: 767.98px)');
      return { matches: m };
    };
    expect(deviceOf(mm(true))).toBe('m');
    expect(deviceOf(mm(false))).toBe('d');
  });
  it('GPC or webdriver → blocked (AC4)', () => {
    expect(blocked({})).toBe(false);
    expect(blocked({ globalPrivacyControl: false, webdriver: false })).toBe(false);
    expect(blocked({ globalPrivacyControl: true })).toBe(true);
    expect(blocked({ webdriver: true })).toBe(true);
  });
  it('sendBeacon(url) with no data; fetch fallback = POST, keepalive, no credentials, no body; else nothing', () => {
    const sendBeacon = vi.fn(() => true);
    const fetchFn = vi.fn(() => Promise.resolve());
    beacon('/e/1/pv/home/en/direct/d', { sendBeacon }, fetchFn);
    expect(sendBeacon.mock.calls).toEqual([['/e/1/pv/home/en/direct/d']]);
    expect(fetchFn).not.toHaveBeenCalled();
    beacon('/e/1/pv/home/en/direct/d', {}, fetchFn);
    expect(fetchFn.mock.calls).toEqual([
      [
        '/e/1/pv/home/en/direct/d',
        { method: 'POST', keepalive: true, credentials: 'omit', cache: 'no-store' },
      ],
    ]);
    expect(() => beacon('/x', {}, undefined)).not.toThrow();
    expect(() =>
      beacon('/x', {
        sendBeacon: () => {
          throw new Error('quota');
        },
      }),
    ).not.toThrow();
  });
});

describe('createTracker – de-duplication in memory (AC5)', () => {
  const make = () => {
    let now = 0;
    const sent: string[] = [];
    const t = createTracker({
      lang: 'ru',
      src: 'direct',
      dev: 'm',
      now: () => now,
      send: (p) => sent.push(p),
    });
    return { t, sent, at: (ms: number) => (now = ms) };
  };
  it('once: one signal per key per load', () => {
    const { t, sent } = make();
    expect(t.once('sec', 'rooms')).toBe(true);
    expect(t.once('sec', 'rooms')).toBe(false);
    expect(t.once('sec', 'faq')).toBe(true);
    expect(sent).toEqual(['/e/1/sec/rooms/ru/direct/m', '/e/1/sec/faq/ru/direct/m']);
  });
  it(`tap: a repeat of the same event:pos within ${REPEAT_MS} ms is dropped`, () => {
    const { t, sent, at } = make();
    t.tap('zalo', 'sticky');
    at(400);
    t.tap('zalo', 'sticky');
    t.tap('zalo', 'contact');
    at(1000);
    t.tap('zalo', 'sticky');
    expect(sent).toEqual([
      '/e/1/zalo/sticky/ru/direct/m',
      '/e/1/zalo/contact/ru/direct/m',
      '/e/1/zalo/sticky/ru/direct/m',
    ]);
  });
  it('an unknown pair sends nothing and does not use up the key', () => {
    const { t, sent } = make();
    expect(t.once('pv', '')).toBe(false);
    expect(t.tap('room', 'gal-x')).toBe(false);
    expect(sent).toEqual([]);
  });
});

// ── page wiring (jsdom) ──────────────────────────────────────────────────────────────────────────────────────────
const PAGE = `
  <header><a href="#book" data-track="plan:header">Plan</a>
    <a href="#vi" data-set-lang="vi" data-track="lang:header"><span>Tiếng Việt</span></a></header>
  <section id="why"></section><section id="rooms">
    <button type="button" data-gallery-open="gal-premium-one-bedroom-1"><span>6 photos</span></button>
    <a href="#book" data-room="premium-one-bedroom-1">Ask</a>
    <a href="#book" data-room="not-a-room">Ask</a></section>
  <section id="faq"><details id="faq-long"><summary>Q1</summary></details>
    <details id="faq-policy"><summary>Q2</summary></details></section>
  <section id="book"><form id="bk-form"><input id="f-name" /></form></section>
  <footer><a href="#zalo" data-track="zalo:footer">Zalo</a><a href="#x" data-track="zalo:menu">bad</a></footer>`;

let visibility: DocumentVisibilityState = 'visible';
beforeEach(() => {
  document.documentElement.lang = 'zh-Hans';
  document.body.innerHTML = PAGE;
  document.body.dataset.trackPage = 'home';
  visibility = 'visible';
  Object.defineProperty(document, 'visibilityState', { configurable: true, get: () => visibility });
  localStorage.clear();
  sessionStorage.clear();
});
afterEach(() => {
  vi.restoreAllMocks();
});

function fakeWin(
  opts: { nav?: Record<string, unknown>; search?: string; referrer?: string; phone?: boolean } = {},
) {
  const sent: string[] = [];
  const nav = { sendBeacon: (u: string) => (sent.push(u), true), ...opts.nav };
  Object.defineProperty(document, 'referrer', {
    configurable: true,
    get: () => opts.referrer ?? '',
  });
  const win = {
    document,
    navigator: nav,
    location: { search: opts.search ?? '', hostname: 'ottimo.vn' },
    matchMedia: () => ({ matches: opts.phone ?? false }),
    fetch: undefined,
    Element,
    innerHeight: 800,
  } as unknown as Window & typeof globalThis;
  return { win, sent };
}
const click = (sel: string) => (document.querySelector(sel) as HTMLElement).click();

describe('startTracking – page wiring', () => {
  it('webdriver or GPC: nothing is wired, nothing sent (AC4)', () => {
    for (const nav of [{ webdriver: true }, { globalPrivacyControl: true }]) {
      const { win, sent } = fakeWin({ nav });
      expect(startTracking(win)).toBeNull();
      click('[data-track="plan:header"]');
      expect(sent).toEqual([]);
    }
  });
  it('pv once on load with the page language (zh-Hans → zh), source group and device; bfcache restore adds none', () => {
    const { win, sent } = fakeWin({ search: '?utm_source=facebook', phone: true });
    startTracking(win);
    window.dispatchEvent(new Event('pageshow'));
    document.dispatchEvent(new Event('visibilitychange'));
    expect(sent).toEqual(['/e/1/pv/home/zh/facebook/m']);
  });
  it('a tab opened in the background counts its pv when first shown', () => {
    visibility = 'hidden';
    const { win, sent } = fakeWin({ referrer: 'https://www.ottimo.vn/' });
    startTracking(win);
    expect(sent).toEqual([]);
    visibility = 'visible';
    document.dispatchEvent(new Event('visibilitychange'));
    document.dispatchEvent(new Event('visibilitychange'));
    expect(sent).toEqual(['/e/1/pv/home/zh/self/d']);
  });
  it('taps: data-track (child element too), double tap = 1, room by data-room, gallery once, invalid pairs dropped', () => {
    const { win, sent } = fakeWin();
    startTracking(win);
    sent.length = 0;
    click('[data-track="plan:header"]');
    click('[data-track="plan:header"]');
    click('[data-track="lang:header"] span');
    click('a[data-room="premium-one-bedroom-1"]');
    click('a[data-room="not-a-room"]');
    click('[data-gallery-open] span');
    click('[data-gallery-open]');
    click('[data-track="zalo:menu"]');
    click('[data-track="zalo:footer"]');
    expect(sent).toEqual([
      '/e/1/plan/header/zh/direct/d',
      '/e/1/lang/header/zh/direct/d',
      '/e/1/room/premium-one-bedroom-1/zh/direct/d',
      '/e/1/gallery/premium-one-bedroom-1/zh/direct/d',
      '/e/1/zalo/footer/zh/direct/d',
    ]);
  });
  it('FAQ: the n-th question once per load; form_start on the first focus only', async () => {
    const { win, sent } = fakeWin();
    startTracking(win);
    sent.length = 0;
    const q2 = document.getElementById('faq-policy') as HTMLDetailsElement;
    q2.open = true;
    q2.dispatchEvent(new Event('toggle'));
    q2.open = false;
    q2.dispatchEvent(new Event('toggle'));
    q2.open = true;
    q2.dispatchEvent(new Event('toggle'));
    const input = document.getElementById('f-name') as HTMLInputElement;
    input.dispatchEvent(new FocusEvent('focusin', { bubbles: true }));
    input.dispatchEvent(new FocusEvent('focusin', { bubbles: true }));
    expect(sent).toEqual(['/e/1/faq/q2/zh/direct/d', '/e/1/form_start/book/zh/direct/d']);
  });
  it('sections: counted once when ≥ 35 % of the viewport or ≥ 50 % of itself (DATA-spec A3 row 2)', () => {
    let cb: IntersectionObserverCallback = () => undefined;
    const observed: string[] = [];
    class FakeIO {
      constructor(fn: IntersectionObserverCallback) {
        cb = fn;
      }
      observe(el: Element) {
        observed.push(el.id);
      }
      unobserve() {}
    }
    const { win, sent } = fakeWin();
    (win as unknown as { IntersectionObserver: unknown }).IntersectionObserver = FakeIO;
    startTracking(win);
    sent.length = 0;
    expect(observed).toEqual(['why', 'rooms', 'book', 'faq']);
    const entry = (id: string, ratio: number, h: number) =>
      ({
        target: document.getElementById(id),
        isIntersecting: ratio > 0,
        intersectionRatio: ratio,
        intersectionRect: { height: h },
        rootBounds: { height: 800 },
      }) as unknown as IntersectionObserverEntry;
    cb([entry('why', 0.2, 200), entry('rooms', 0.1, 300)], {} as IntersectionObserver); // 25 %, 37.5 % of 800
    cb(
      [entry('why', 0.5, 250), entry('rooms', 0.9, 700), entry('faq', 0, 0)],
      {} as IntersectionObserver,
    );
    expect(sent).toEqual(['/e/1/sec/rooms/zh/direct/d', '/e/1/sec/why/zh/direct/d']);
  });
  it('sets no cookie and writes no browser storage (AC2)', () => {
    const { win } = fakeWin();
    const before = document.cookie;
    startTracking(win);
    click('[data-track="plan:header"]');
    click('[data-gallery-open]');
    expect(document.cookie).toBe(before);
    expect(localStorage.length).toBe(0);
    expect(sessionStorage.length).toBe(0);
  });
});

describe('counting copy – CPY final / SEC approved, 5 languages (SEC R5-04)', () => {
  for (const l of LANGS) {
    it(`${l}: C1 is the last sentence of the Cookies section, verbatim; footer.counting verbatim`, () => {
      // the Cookies section = the one whose heading names cookies; its first sentence stays "sets no cookies…"
      const cookies = PRIVACY_NOTICE[l].sections.find((s) =>
        s.h.toLowerCase().includes(COOKIE_WORD[l].toLowerCase().replace(/s$/, '')),
      );
      expect(cookies?.p).toHaveLength(2);
      expect(cookies?.p[0]).toContain(COOKIE_WORD[l]);
      expect(cookies?.p.at(-1)).toBe(COUNTING_SENTENCE[l]);
      expect(
        PRIVACY_NOTICE[l].sections.flatMap((s) => s.p).filter((p) => p === COUNTING_SENTENCE[l]),
      ).toHaveLength(1);
      expect(COPY[l].footer.counting).toBe(COUNTING_FOOTER[l]);
    });
    it(`${l}: no digit, %, emoji or banned word; names cookies and IP`, () => {
      for (const s of [COUNTING_SENTENCE[l], COUNTING_FOOTER[l]]) {
        expect(s).not.toMatch(/[0-9%]|\p{Extended_Pictographic}/u);
        for (const re of BANNED) expect(s.match(re)?.[0] ?? null, String(re)).toBeNull();
        expect(s).toContain(COOKIE_WORD[l]);
      }
      expect(COUNTING_SENTENCE[l]).toContain('IP');
    });
  }
  it('one new notice label for all languages', () => {
    expect(PRIVACY_NOTICE.version).toBe('2026-12-08');
    for (const l of LANGS) expect(PRIVACY_NOTICE[l].version).toContain('2026-12-08');
  });
});
