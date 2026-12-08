import { describe, expect, it } from 'vitest';
import { HTML_LANG, SITE_URL, alternatesFor, langOfHtml, langOfPath, pathFor } from './i18n';
import { HTML_LANG as DIST_HTML_LANG } from '../../scripts/dist-checks.mjs';
import { robotsTxt } from './robots';
import { jsonForScript } from './seo';

describe('URL rules (ADR-014 3.2)', () => {
  it('English at the root without prefix, Vietnamese under /vi/, trailing slash always', () => {
    expect(pathFor('en')).toBe('/');
    expect(pathFor('vi')).toBe('/vi/');
    expect(pathFor('en', 'rooms/the-pine')).toBe('/rooms/the-pine/');
    expect(pathFor('vi', '/rooms/the-pine/')).toBe('/vi/rooms/the-pine/');
  });

  it('LP-v2: Korean /ko/, Simplified Chinese /zh/, Russian /ru/ (ARC lp-v2 3.1)', () => {
    expect(pathFor('ko')).toBe('/ko/');
    expect(pathFor('zh', 'privacy')).toBe('/zh/privacy/');
    expect(pathFor('ru')).toBe('/ru/');
    expect(langOfPath('/zh/privacy/')).toBe('zh');
    expect(langOfPath('/ru/')).toBe('ru');
  });

  it('html lang: zh-Hans for Simplified Chinese, the bare code elsewhere; the dist checks use the same map', () => {
    expect(HTML_LANG).toEqual({ en: 'en', vi: 'vi', ko: 'ko', zh: 'zh-Hans', ru: 'ru' });
    expect(DIST_HTML_LANG).toEqual(HTML_LANG);
    expect(langOfHtml('zh-Hans')).toBe('zh');
    expect(langOfHtml('ko')).toBe('ko');
    expect(langOfHtml('ja')).toBe('en');
  });

  it('reads the language of a path', () => {
    expect(langOfPath('/')).toBe('en');
    expect(langOfPath('/vi/')).toBe('vi');
    expect(langOfPath('/vintage/')).toBe('en');
    expect(langOfPath('/en/x/')).toBe('en');
  });

  it('hreflang: every language (bare codes – ADR-014 3.3) + x-default = English of the same page', () => {
    expect(alternatesFor('')).toEqual([
      { hreflang: 'en', href: `${SITE_URL}/` },
      { hreflang: 'vi', href: `${SITE_URL}/vi/` },
      { hreflang: 'ko', href: `${SITE_URL}/ko/` },
      { hreflang: 'zh', href: `${SITE_URL}/zh/` },
      { hreflang: 'ru', href: `${SITE_URL}/ru/` },
      { hreflang: 'x-default', href: `${SITE_URL}/` },
    ]);
    expect(alternatesFor('privacy').map((a) => a.href)).toContain(`${SITE_URL}/zh/privacy/`);
  });
});

describe('robots.txt and JSON-LD', () => {
  it('preview builds block everything; production allows / except /v1/ and links the sitemap', () => {
    expect(robotsTxt(false, 'https://ottimo.vn')).toBe('User-agent: *\nDisallow: /\n');
    const prod = robotsTxt(true, 'https://ottimo.vn');
    expect(prod).toContain('Allow: /\n');
    expect(prod).toContain('Disallow: /v1/\n');
    expect(prod).toContain('Disallow: /e/\n'); // FB-INV-014 counting route
    expect(prod).toContain('Sitemap: https://ottimo.vn/sitemap-index.xml');
  });

  it('JSON for a script block cannot close the tag', () => {
    expect(jsonForScript({ a: '</script><script>alert(1)</script>' })).not.toContain('<');
  });
});
