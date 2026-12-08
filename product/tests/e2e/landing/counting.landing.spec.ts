// FB-INV-014 – anonymous visit counting C+ (DATA-spec E1 AC2–AC6 + E2E list; SEC FB-R3-SEC-DATA-04, FB-R5-SEC-DATA-07).
// Runs on the live-form test build (dist-booking-live) – the build kind that ships the counting module with the privacy
// notice (VISIT_COUNTING); serve.mjs answers POST /e/1/… with 204 like Caddyfile.landing. Playwright's browser has
// navigator.webdriver = true, so the module sends NOTHING unless a test overrides it with addInitScript – the override
// lives only here, never in the bundle (dist-checks TRACK_TEST_SWITCHES).
// Contact links are never followed: a bubble-phase handler cancels the navigation after the module (capture) counted.
import {
  expect,
  test,
  type Browser,
  type BrowserContext,
  type BrowserContextOptions,
  type Page,
  type Request,
} from '@playwright/test';
import {
  LIVE_URL,
  LOCALE,
  cspViolations,
  recordCsp,
  scrollThrough,
  watchForeignRequests,
} from './helpers.js';

test.use({ baseURL: LIVE_URL });

const SECTIONS = ['why', 'rooms', 'amenities', 'location', 'book', 'faq', 'contact'];

/** Pretend not to be automated (DATA-spec A5.2: E2E that checks sending overrides webdriver). */
async function asVisitor(context: BrowserContext, { gpc = false } = {}) {
  await context.addInitScript((g) => {
    Object.defineProperty(Navigator.prototype, 'webdriver', { get: () => false });
    if (g) Object.defineProperty(Navigator.prototype, 'globalPrivacyControl', { get: () => true });
  }, gpc);
}

/** Every /e/ request of the page, with what was sent. */
function watchCounts(page: Page) {
  const reqs: Request[] = [];
  page.on('request', (r) => {
    if (new URL(r.url()).pathname.startsWith('/e/')) reqs.push(r);
  });
  return {
    reqs,
    paths: () => reqs.map((r) => new URL(r.url()).pathname),
  };
}

/** The public API of the live build is not under test here: answer it quietly (price block stays static). */
async function quietApi(page: Page) {
  await page.route('**/v1/public/**', (route) =>
    route.fulfill({ status: 404, contentType: 'application/json', body: '{"code":"NOT_FOUND"}' }),
  );
}

/** Cancel link navigation (bubble phase – after the counting module's capture listener). */
async function stayOnPage(page: Page) {
  await page.evaluate(() =>
    document.addEventListener('click', (e) => {
      if ((e.target as Element).closest('a[href^="https://"], a[href^="tel:"], a[href^="mailto:"]'))
        e.preventDefault();
    }),
  );
}

async function newVisitor(browser: Browser, opts: BrowserContextOptions = {}, gpc = false) {
  const context = await browser.newContext({ locale: 'en-US', ...opts });
  await asVisitor(context, { gpc });
  const page = await context.newPage();
  await quietApi(page);
  await recordCsp(page);
  return {
    context,
    page,
    counts: watchCounts(page),
    foreign: watchForeignRequests(page, LIVE_URL),
  };
}

test('TC-LP-040 automated browser (navigator.webdriver) sends nothing; GPC sends nothing (AC4)', async ({
  browser,
}) => {
  // default Playwright context = webdriver true
  const context = await browser.newContext();
  const page = await context.newPage();
  await quietApi(page);
  const counts = watchCounts(page);
  await page.goto('/', { waitUntil: 'load' });
  await scrollThrough(page);
  await page.locator('a[data-track="plan:hero"]').click();
  expect(counts.paths()).toEqual([]);
  await context.close();

  const v = await newVisitor(browser, {}, true);
  await v.page.goto('/', { waitUntil: 'load' });
  await scrollThrough(v.page);
  await v.page.locator('a[data-track="plan:hero"]').click();
  expect(
    await v.page.evaluate(
      () => (navigator as Navigator & { globalPrivacyControl?: boolean }).globalPrivacyControl,
    ),
  ).toBe(true);
  expect(v.counts.paths()).toEqual([]);
  await v.context.close();
});

for (const [path, lang] of [
  ['/', 'en'],
  ['/ru/', 'ru'],
  ['/zh/', 'zh'],
] as const) {
  test(`TC-LP-041 ${path}: exactly one pv with the page language; empty same-origin POST, 204, no cookie, no storage, CSP clean (AC2, AC3, AC5)`, async ({
    browser,
  }) => {
    const v = await newVisitor(browser, {
      locale: LOCALE[lang],
      viewport: { width: 1280, height: 800 },
    });
    await v.page.goto(path, { waitUntil: 'load' });
    await expect.poll(() => v.counts.paths()).toEqual([`/e/1/pv/home/${lang}/direct/d`]);
    const r = v.counts.reqs[0]!;
    expect(r.method()).toBe('POST');
    expect(new URL(r.url()).search).toBe('');
    expect(new URL(r.url()).origin).toBe(new URL(LIVE_URL).origin);
    expect(r.postData() ?? '').toBe('');
    const headers = await r.allHeaders();
    expect(headers['cookie']).toBeUndefined();
    expect(headers['content-length'] ?? '0').toBe('0');
    expect((await r.response())?.status()).toBe(204);
    // reload = a new page load = counted again; history back from another page (bfcache) is not
    await v.page.reload({ waitUntil: 'load' });
    await expect.poll(() => v.counts.paths().length).toBe(2);
    expect(await v.context.cookies()).toEqual([]);
    expect(
      await v.page.evaluate(() => [Object.keys(localStorage), Object.keys(sessionStorage)]),
    ).toEqual([[], []]);
    expect(await cspViolations(v.page)).toEqual([]);
    expect(v.foreign).toEqual([]);
    await v.context.close();
  });
}

test('TC-LP-042 scrolling the whole page counts the 7 sections once each (AC5)', async ({
  browser,
}) => {
  const v = await newVisitor(browser, { viewport: { width: 1280, height: 800 } });
  await v.page.goto('/', { waitUntil: 'load' });
  await scrollThrough(v.page);
  await v.page.evaluate(() => window.scrollTo(0, 0));
  await scrollThrough(v.page);
  await expect
    .poll(() =>
      v.counts
        .paths()
        .filter((p) => p.startsWith('/e/1/sec/'))
        .sort(),
    )
    .toEqual(SECTIONS.map((s) => `/e/1/sec/${s}/en/direct/d`).sort());
  expect(v.counts.paths().filter((p) => p.startsWith('/e/1/pv/'))).toHaveLength(1);
  await v.context.close();
});

test('TC-LP-043 opening a room gallery counts gallery/<slug> once; the room link counts room/<slug> (AC5)', async ({
  browser,
}) => {
  const v = await newVisitor(browser, { viewport: { width: 1280, height: 800 } });
  await v.page.goto('/', { waitUntil: 'load' });
  const open = v.page.locator('[data-gallery-open="gal-premium-one-bedroom-1"]');
  await open.scrollIntoViewIfNeeded();
  await open.click();
  await v.page.keyboard.press('Escape');
  await open.click();
  await v.page.keyboard.press('Escape');
  await v.page.locator('a[data-room="premium-one-bedroom-1"]').click();
  await expect
    .poll(() => v.counts.paths().filter((p) => /\/(gallery|room)\//.test(p)))
    .toEqual([
      '/e/1/gallery/premium-one-bedroom-1/en/direct/d',
      '/e/1/room/premium-one-bedroom-1/en/direct/d',
    ]);
  await v.context.close();
});

test('TC-LP-044 phone (390 px): Zalo in the action bar counts zalo/sticky/…/m; a double tap counts once', async ({
  browser,
}) => {
  const v = await newVisitor(browser, {
    viewport: { width: 390, height: 844 },
    isMobile: true,
    hasTouch: true,
  });
  await v.page.goto('/', { waitUntil: 'load' });
  await stayOnPage(v.page);
  await v.page.locator('#amenities').scrollIntoViewIfNeeded();
  const zalo = v.page.locator('#stickybar a[data-track="zalo:sticky"]');
  await expect(zalo).toBeVisible();
  await zalo.dblclick();
  await expect
    .poll(() => v.counts.paths().filter((p) => p.startsWith('/e/1/zalo/')))
    .toEqual(['/e/1/zalo/sticky/en/direct/m']);
  expect(v.counts.paths()[0]).toBe('/e/1/pv/home/en/direct/m');
  await v.context.close();
});

test('TC-LP-045 changing language counts lang/header, then the new page counts pv with src = self (AC6)', async ({
  browser,
}) => {
  const v = await newVisitor(browser, { viewport: { width: 1280, height: 800 } });
  await v.page.goto('/', { waitUntil: 'load' });
  await v.page.locator('details.lang-pick summary').click();
  await Promise.all([
    v.page.waitForURL('**/ru/'),
    v.page.locator('details.lang-pick a[hreflang="ru"]').click(),
  ]);
  await expect
    .poll(() => v.counts.paths())
    .toEqual([
      '/e/1/pv/home/en/direct/d',
      '/e/1/lang/header/en/direct/d',
      '/e/1/pv/home/ru/self/d',
    ]);
  await v.context.close();
});

test('TC-LP-046 ?utm_source=facebook → src facebook; a Maps tap and an FAQ question count too (AC6)', async ({
  browser,
}) => {
  const v = await newVisitor(browser, { viewport: { width: 1280, height: 800 } });
  await v.page.goto('/?utm_source=facebook&utm_campaign=x', { waitUntil: 'load' });
  await stayOnPage(v.page);
  await v.page.locator('a[data-track="map:location"]').click();
  const q1 = v.page.locator('#faq details').first().locator('summary');
  await q1.scrollIntoViewIfNeeded();
  await q1.click();
  await expect
    .poll(() => v.counts.paths().filter((p) => !p.startsWith('/e/1/sec/')))
    .toEqual([
      '/e/1/pv/home/en/facebook/d',
      '/e/1/map/location/en/facebook/d',
      '/e/1/faq/q1/en/facebook/d',
    ]);
  for (const r of v.counts.reqs) expect(r.url()).not.toContain('utm');
  await v.context.close();
});
