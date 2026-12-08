// Checks on the built site (ADR-014 2.4–2.6, 3.3, 5, 7, 9; concept v1.2.1 2.3, 5.5, 11, 12; US-151 AC3, US-153 AC8).
// `pnpm test` builds the booking-form review build and the live-form test build first; turbo runs `build` (dist/)
// before `test`.
//  - dist/                 = the production build: feature off → no form, no form script, no privacy page;
//  - dist-booking-preview/ = review build with the form rendered (never deployed) → the form rules of SEC UXD-08;
//  - dist-booking-live/    = LANDING_BOOKING_FORM=true (slug dl01, same-origin API) → what ottimo.vn serves once the
//    production Desk runs (US-155 v1.0): api transport, privacy notice pages, footer link.
import { existsSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import * as checks from '../../scripts/dist-checks.mjs';
import { en as copyEn } from '../content/en';
import { ko as copyKo } from '../content/ko';
import { PRIVACY_NOTICE } from '../content/privacy';
import { ru as copyRu } from '../content/ru';
import { vi as copyVi } from '../content/vi';
import { zh as copyZh } from '../content/zh';
import { COUNTING_SENTENCE } from '../content/counting.fixture';
import {
  BOOKING_REQUEST_ENABLED,
  PUBLIC_FORM_API_BASE,
  VISIT_COUNTING,
} from '../lib/booking-request';
import allow from '../lib/track-allowlist.json';
import { HTML_LANG, INDEXABLE, LANGS, PREFIXED_LANGS, SITE_URL } from '../lib/i18n';

// Every published language (FB-R4-FE-B-LPV2M-01: ko/zh/ru too – the notice is a legal text in all 5).
const COPY = { en: copyEn, vi: copyVi, ko: copyKo, zh: copyZh, ru: copyRu } as const;

const builds = [
  { name: 'dist', form: BOOKING_REQUEST_ENABLED, live: BOOKING_REQUEST_ENABLED },
  { name: 'dist-booking-preview', form: true, live: false },
  { name: 'dist-booking-live', form: true, live: true },
] as const;

describe.each(builds)('$name', ({ name, form, live }) => {
  const dir = fileURLToPath(new URL(`../../${name}`, import.meta.url));
  if (!existsSync(dir))
    throw new Error(
      `${name}/ missing – run \`pnpm --filter @ottimo/landing-web build\` / \`build:booking-preview\``,
    );
  const d = checks.loadDist(dir);
  // FB-INV-014: the counting module ships with the notice (VISIT_COUNTING), never in the review build.
  const counting = name === 'dist' ? VISIT_COUNTING : name === 'dist-booking-live';
  const opts = {
    siteUrl: SITE_URL,
    langs: [...LANGS],
    indexable: name === 'dist' ? INDEXABLE : false,
    bookingRequest: form,
    apiOrigin: name === 'dist' ? PUBLIC_FORM_API_BASE : '',
    counting,
    allow,
  };

  it('visit counting (FB-INV-014 AC1/AC7/AC8, SEC R5-07): valid data-track pairs, every contact/Maps/Facebook/#book link tagged, module ≤ 2 KB gzip on every page with the footer line – or no module and no line; no test switch', () => {
    expect(checks.checkTracking(d, opts)).toEqual([]);
  });
  if (counting)
    it('visit counting: footer.counting verbatim on every page, C1 sentence once on each privacy page (CPY final, SEC 08/12)', () => {
      for (const p of d.html) {
        const lang = (PREFIXED_LANGS as readonly string[]).includes(p.path.split('/')[1] ?? '')
          ? (p.path.split('/')[1] as keyof typeof COPY)
          : 'en';
        expect(p.source, p.path).toContain(
          `<span class="f-count">${COPY[lang].footer.counting}</span>`,
        );
      }
      for (const l of LANGS) {
        const page = d.html.find((p) => p.path === (l === 'en' ? '/privacy/' : `/${l}/privacy/`))!;
        expect(page.source.split(COUNTING_SENTENCE[l]).length - 1, l).toBe(1);
      }
    });

  it('builds the home page and a 404 of every language (+ the privacy notice with the form) – LP-v2: en vi ko zh ru', () => {
    const pages = ['/', '/404/', ...PREFIXED_LANGS.flatMap((l) => [`/${l}/`, `/${l}/404/`])];
    const privacy = form ? ['/privacy/', ...PREFIXED_LANGS.map((l) => `/${l}/privacy/`)] : [];
    expect(d.html.map((p) => p.path).sort()).toEqual([...pages, ...privacy].sort());
    expect(PREFIXED_LANGS).toEqual(['vi', 'ko', 'zh', 'ru']);
  });
  it('html lang by language (zh-Hans on /zh/), one language list with 5 plain links, current page marked', () => {
    for (const p of d.html) {
      const lang = (p.path.split('/')[1] ?? '') as keyof typeof HTML_LANG;
      const want = HTML_LANG[lang] && lang !== 'en' ? HTML_LANG[lang] : 'en';
      expect(p.source, p.path).toContain(`<html lang="${want}"`);
      const pick = p.source.match(/<details class="lang-pick">[\s\S]*?<\/details>/)?.[0] ?? '';
      const links = [...pick.matchAll(/<a href="([^"]+)" hreflang="([^"]+)" lang="([^"]+)"/g)];
      expect(
        links.map((m) => m[2]),
        p.path,
      ).toEqual([...LANGS]);
      expect(
        links.map((m) => m[3]),
        p.path,
      ).toEqual(LANGS.map((l) => HTML_LANG[l]));
      expect((pick.match(/aria-current="page"/g) ?? []).length, p.path).toBe(1);
    }
  });
  it('LP-v2 fonts: each ko/zh/ru stylesheet only on its own pages, within its budget (ARC lp-v2 3.3)', () => {
    expect(checks.checkLangFonts(d)).toEqual([]);
  });
  it('form endpoint: preview never sends; live = api, slug, notice version, same-origin API (US-155 v1.0)', () => {
    expect(checks.checkFormEndpoint(d, opts)).toEqual([]);
    const forms = d.html
      .map((p) => checks.tags(p.source).find((x) => x.name === 'form'))
      .filter((x) => !!x)
      .map((x) => x.attrs as Record<string, string>);
    expect(forms).toHaveLength(form ? LANGS.length : 0);
    for (const f of forms) {
      expect(f['data-transport']).toBe(live ? 'api' : 'preview');
      if (live) expect(f['data-consent-version']).toBe(PRIVACY_NOTICE.version);
    }
  });
  if (form)
    it('privacy notice: a page per language with the anchor the form links to, one machine-readable version = the form consentVersion, footer link on every page', () => {
      expect(checks.checkNoticeVersion(d)).toEqual([]);
      for (const l of LANGS) {
        const path = l === 'en' ? '/privacy/' : `/${l}/privacy/`;
        const page = d.html.find((p) => p.path === path)!;
        expect(page.source, path).toContain(`id="${PRIVACY_NOTICE[l].anchor}"`);
        expect(page.source, path).toContain(PRIVACY_NOTICE[l].version);
        expect(page.source, path).toContain(`data-notice-version="${PRIVACY_NOTICE.version}"`);
        expect(page.source, path).toContain(
          `<meta name="ottimo-notice-version" content="${PRIVACY_NOTICE.version}"`,
        );
        // ko/zh/ru: "This is a translation – EN/VI apply" (SEC LP-v2 2.5)
        expect(page.source.includes('class="privacy-tr"'), path).toBe(!['en', 'vi'].includes(l));
        const home = d.html.find((p) => p.path === (l === 'en' ? '/' : `/${l}/`))!;
        expect(home.source, path).toContain(`href="${path}#${PRIVACY_NOTICE[l].anchor}"`);
      }
      expect(PRIVACY_NOTICE.ko.anchor).toBe('booking-requests');
      for (const p of d.html.filter((x) => !/404/.test(x.path)))
        expect(p.source, p.path).toMatch(/<a href="(\/(vi|ko|zh|ru))?\/privacy\/">/);
    });
  if (form)
    it('privacy notice: every sentence of PRIVACY_NOTICE and consentMore is on the built page verbatim, 5 languages (SEC notice 2026-10-31 1.4, FB-R4-FE-B-LPV2M-01)', () => {
      const text = (src: string) =>
        src
          .replace(/<[^>]+>/g, ' ')
          .replace(/&#(\d+);/g, (_, n: string) => String.fromCodePoint(Number(n)))
          .replace(/&#x([0-9a-f]+);/gi, (_, n: string) => String.fromCodePoint(parseInt(n, 16)))
          .replace(/&quot;/g, '"')
          .replace(/&lt;/g, '<')
          .replace(/&gt;/g, '>')
          .replace(/&amp;/g, '&')
          .replace(/\s+/g, ' ');
      expect(Object.keys(COPY).sort()).toEqual([...LANGS].sort());
      for (const lang of LANGS) {
        const home = lang === 'en' ? '/' : `/${lang}/`;
        const path = `${home}privacy/`;
        const page = text(d.html.find((p) => p.path === path)!.source);
        const copy = PRIVACY_NOTICE[lang];
        for (const s of [
          copy.h1,
          copy.intro,
          ...copy.sections.flatMap((x) => [x.h, ...x.p]),
          copy.version,
        ])
          expect(page, `${path}: ${s.slice(0, 60)}`).toContain(s);
        const homeText = text(d.html.find((p) => p.path === home)!.source);
        expect(homeText, `${home} consentMore`).toContain(COPY[lang].book.form.consentMore);
      }
    });
  it('has no inline script/style, no style= or on*= attribute (CSP, ADR-014 2.4)', () => {
    expect(checks.checkInlineCode(d)).toEqual([]);
  });
  it('loads nothing from another origin, sets no cookie; calls no network unless the form is on (SEC C-1)', () => {
    expect(checks.checkThirdParty(d, SITE_URL, opts)).toEqual([]);
  });
  it('has exactly one H1 per page', () => {
    expect(checks.checkSingleH1(d)).toEqual([]);
  });
  it('forms: none while off; rendered = hidden, no action, honeypot, unticked consent (SEC UXD-08); no OTA link', () => {
    expect(checks.checkForms(d, opts)).toEqual([]);
  });
  it('wording: boutique stay, no room count, no plain "Book", no hotel wording, no fees on the page (FB-INV-002, INV 24/10)', () => {
    expect(checks.checkWording(d)).toEqual([]);
  });
  it('declares lang, canonical, two-way hreflang + x-default, OG, JSON-LD (ADR-014 3.3, 5)', () => {
    expect(checks.checkSeo(d, opts)).toEqual([]);
  });
  it('has a sitemap with every language + x-default and robots.txt for the build mode', () => {
    expect(checks.checkSitemapRobots(d, opts)).toEqual([]);
  });
  it('uses only the brand palette in built CSS, inline SVG and SVG files (Brand Guidelines v1.0)', () => {
    expect(checks.checkBrandColors(d)).toEqual([]);
  });
  it('stays within the byte budgets (concept 12.2, ADR-014 7.7 and 9)', () => {
    expect(checks.checkBudgets(d, opts)).toEqual([]);
  });
  it('gives every photo width/height/alt, lazy except the hero, ≤ 960 w on phones', () => {
    expect(checks.checkImages(d)).toEqual([]);
  });
  it('only uses characters covered by the self-hosted font subsets (concept 3.3)', () => {
    expect(checks.checkGlyphCoverage(d)).toEqual([]);
  });
  if (!form)
    it('ships no booking-form code and no JetBrains Mono while the form is off', () => {
      expect(d.files.filter((f) => /BookingForm|jetbrains-mono/.test(f))).toEqual([]);
    });
  else
    it('ships JetBrains Mono latin 400 for the request number (UXD FE-S4-21)', () => {
      expect(
        d.files.filter((f) => /jetbrains-mono-latin-400-normal\.[\w-]+\.woff2$/.test(f)),
      ).toHaveLength(1);
    });
});
