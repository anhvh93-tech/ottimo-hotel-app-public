/**
 * R5 owner-password-reset admin command (INV 15/12; frame of the 2FA operator reset, SEC 06.33 / ESC-027 B) on the
 * real PostgreSQL. The CLI runs in-process (runOwnerPasswordReset) with a piped stdin and captured output, against
 * a Nest/Fastify app on the same DB for the sign-in path: temporary password → 2-step code still asked →
 * PASSWORD_CHANGE_REQUIRED → change → the next sign-in still asks for the 2-step code.
 * Fake data only (owner@example.test).
 */
import { Readable } from 'node:stream';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { OWNER_RESET_EXIT, runOwnerPasswordReset } from '../../src/admin/owner-password-reset-cli';
import type { Database } from '../../src/db/database';
import { base32Decode, totpAt, totpStep } from '../../src/modules/identity/public/totp';
import {
  Client,
  type FeatureApp,
  P,
  TEST_PASSWORD,
  cookieValue,
  seedSprint1Params,
  setPassword,
  startFeatureApp,
} from '../helpers/feature-app';
import { HAS_DB, T0, type TestTenant, appDatabase, createTenant } from '../helpers/tenant';

// The temporary password of this test. Every assertion below checks it never leaves the command.
const TEMP = 'Calm-pine-morning-4417';

describe.skipIf(!HAS_DB)('owner-password-reset admin command (R5)', () => {
  let db: Database;
  let fa: FeatureApp;
  let solo: TestTenant; // one owner + one manager
  let pair: TestTenant; // two active owners
  let lone: TestTenant; // one owner + a disabled second owner
  let secret: Buffer;

  beforeAll(async () => {
    db = appDatabase(6);
    solo = await createTenant(db, { users: { own: ['owner'], mgr: ['manager'] } });
    pair = await createTenant(db, { users: { own: ['owner'], own2: ['owner'] } });
    lone = await createTenant(db, { users: { own: ['owner'], gone: ['owner'] } });
    for (const t of [solo, pair, lone]) {
      await seedSprint1Params(db, t);
      for (const u of Object.keys(t.users)) await setPassword(db, t, u);
    }
    await db.withContext(lone.ctx(), (tx) =>
      tx.query(`UPDATE app_user SET status = 'disabled' WHERE id = $1`, [lone.users.gone!.id]),
    );
    await db.withContext(solo.ctx(), (tx) =>
      tx.query(`UPDATE app_user SET email = 'owner@example.test' WHERE id = $1`, [
        solo.users.own!.id,
      ]),
    );
    fa = await startFeatureApp(db);
    fa.clock.set(T0);
  });
  afterAll(async () => {
    await fa?.close();
    await db?.close();
  });

  async function run(argv: string[], stdin: string | null, opts: { tty?: boolean } = {}) {
    const out: string[] = [];
    const err: string[] = [];
    const stream = Readable.from(stdin === null ? [] : [Buffer.from(stdin, 'utf8')]) as Readable & {
      isTTY?: boolean;
    };
    if (opts.tty) stream.isTTY = true;
    const code = await runOwnerPasswordReset({
      argv,
      stdin: stream,
      out: (l) => out.push(l),
      err: (l) => err.push(l),
      db,
      clock: fa.clock,
    });
    return { code, out, err, all: [...out, ...err].join('\n') };
  }
  const args = (t: TestTenant, user = 'own', extra: string[] = []) => [
    '--username',
    t.users[user]!.username,
    '--operator',
    'ops.test',
    '--ticket',
    'VER-PW-1',
    '--reason',
    'owner forgot the password (test)',
    ...extra,
  ];
  const q = <R extends Record<string, unknown>>(
    t: TestTenant,
    sql: string,
    params: unknown[] = [],
  ) => db.withContext(t.ctx(), (tx) => tx.query<R>(sql, params));
  const hashOf = async (t: TestTenant, user: string) =>
    (
      await q<{ h: string }>(t, 'SELECT password_hash AS h FROM app_user WHERE id = $1', [
        t.users[user]!.id,
      ])
    ).rows[0]!.h;
  const login = (t: TestTenant, user: string, password: string) =>
    fa.app.inject({
      method: 'POST',
      url: '/v1/auth/login',
      payload: { username: t.users[user]!.username, password },
    });
  const code = (d = 0) => totpAt(secret, totpStep(fa.clock.now()) + d);

  it('setup: the only owner enrols 2-step verification through the API', async () => {
    const res = await login(solo, 'own', TEST_PASSWORD);
    expect(res.statusCode).toBe(200);
    const c = new Client(fa, cookieValue(res, 'ottimo_sid')!);
    const setup = await c.send('POST', '/v1/me/2fa/setup', { currentPassword: TEST_PASSWORD });
    expect(setup.statusCode).toBe(200);
    secret = base32Decode(
      new URL(setup.json().otpauthUri.replace('otpauth://', 'https://')).searchParams.get(
        'secret',
      )!,
    );
    const conf = await c.send('POST', '/v1/me/2fa/confirm', { totpCode: code() });
    expect(conf.statusCode).toBe(200);
  });

  it('exit 2: bad arguments or stdin – nothing read from the DB, nothing changed, password never echoed', async () => {
    const before = await hashOf(solo, 'own');
    const cases: Array<[string[], string | null, { tty?: boolean }?]> = [
      [args(solo).slice(0, 6), `${TEMP}\n`], // --reason missing
      [args(solo, 'own', ['--password', TEMP]), `${TEMP}\n`], // a password flag is refused, not used
      [[...args(solo).slice(0, 7), `--reason=${TEMP}`], `${TEMP}\n`],
      [[...args(solo), '--operator', 'again'], `${TEMP}\n`],
      [args(solo), `${TEMP}\nsecond line\n`],
      [args(solo), ''],
      [args(solo), '\n'],
      [args(solo), null],
      [args(solo), `${TEMP}\n`, { tty: true }],
      [args(solo), `${'x'.repeat(2000)}\n`],
    ];
    for (const [argv, stdin, opts] of cases) {
      const r = await run(argv, stdin, opts);
      expect(r.code, argv.join(' ')).toBe(OWNER_RESET_EXIT.usage);
      expect(r.out).toEqual([]);
      expect(r.err).toHaveLength(1);
      expect(r.err[0]).toMatch(/^usage: /);
      expect(r.all).not.toContain(TEMP);
    }
    expect(await hashOf(solo, 'own')).toBe(before);
  });

  it('exit 4: the temporary password breaks the policy – nothing changed, the value never printed', async () => {
    const before = await hashOf(solo, 'own');
    const bad = [
      'Short-1',
      'password1234',
      `Xy-${solo.users.own!.username}-77`,
      'My-ottimo-place-2026',
      'x'.repeat(257),
    ];
    for (const pw of bad) {
      const r = await run(args(solo), `${pw}\n`);
      expect(r.code, pw.slice(0, 8)).toBe(OWNER_RESET_EXIT.policy);
      expect(r.out).toEqual([]);
      expect(r.err).toHaveLength(1);
      expect(r.err[0]).toMatch(/^policy: temporary password .+ – nothing changed$/);
      expect(r.all).not.toContain(pw);
    }
    expect(await hashOf(solo, 'own')).toBe(before);
    const audit = await q<{ n: number }>(
      solo,
      `SELECT count(*)::int AS n FROM audit_event WHERE action = 'user.password_reset_by_operator'`,
    );
    expect(audit.rows[0]!.n).toBe(0);
  });

  it('exit 3: unknown user, not an owner, another active owner can use Desk – nothing changed', async () => {
    const unknown = await run(['--username', 'nobody.here', ...args(solo).slice(2)], `${TEMP}\n`);
    expect(unknown.code).toBe(OWNER_RESET_EXIT.refused);
    expect(unknown.err).toEqual(['refused: no account with this username']);

    const mgrBefore = await hashOf(solo, 'mgr');
    const mgr = await run(args(solo, 'mgr'), `${TEMP}\n`);
    expect(mgr.code).toBe(OWNER_RESET_EXIT.refused);
    expect(mgr.err).toEqual(['refused: this account is not an owner']);
    expect(await hashOf(solo, 'mgr')).toBe(mgrBefore);

    const pairBefore = await hashOf(pair, 'own');
    const other = await run(args(pair), `${TEMP}\n`);
    expect(other.code).toBe(OWNER_RESET_EXIT.refused);
    expect(other.err[0]).toMatch(/^refused: another active owner .+ use Desk/);
    expect(await hashOf(pair, 'own')).toBe(pairBefore);
    for (const r of [unknown, mgr, other]) {
      expect(r.out).toEqual([]);
      expect(r.all).not.toContain(TEMP);
    }
  });

  it('a disabled second owner does not count: the remaining owner can be reset', async () => {
    const r = await run(args(lone), `${TEMP}\n`);
    expect(r.code).toBe(OWNER_RESET_EXIT.ok);
    // no e-mail on file: said plainly, and the outbox row is still queued (ops-check email_dead reports it)
    expect(r.out[0]).toMatch(/no e-mail on file/);
  });

  it('exit 0: one transaction – hash, temporary flag, sessions, lock cleared, 2FA kept, audit, e-mail', async () => {
    fa.clock.set(new Date(T0.getTime() + 3600_000));
    // A live session, a half-done 2-step login and a hard login lock before the reset.
    const live = await login(solo, 'own', TEST_PASSWORD); // 401 MFA_REQUIRED → challenge row
    expect(live.json().code).toBe('MFA_REQUIRED');
    await q(
      solo,
      `UPDATE app_user SET status = 'locked', locked_until = NULL, failed_login_count = 4, lock_count_24h = 2
        WHERE id = $1`,
      [solo.users.own!.id],
    );
    const before = await q<{ roles_version: number; sessions: number }>(
      solo,
      `SELECT roles_version,
              (SELECT count(*)::int FROM user_session s WHERE s.user_id = u.id AND s.revoked_at IS NULL) AS sessions
         FROM app_user u WHERE u.id = $1`,
      [solo.users.own!.id],
    );
    expect(before.rows[0]!.sessions).toBeGreaterThan(0);

    const r = await run(args(solo), `${TEMP}\r\n`);
    expect(r.code).toBe(OWNER_RESET_EXIT.ok);
    expect(r.err).toEqual([]);
    expect(r.out).toHaveLength(1);
    expect(r.out[0]).toBe(
      `ok: temporary password set, change required at next sign-in, 2-step verification kept, ` +
        `${before.rows[0]!.sessions} session(s) revoked, login lock cleared, security e-mail queued to o***@e***.test`,
    );
    expect(r.all).not.toContain(TEMP);
    expect(r.all).not.toContain('owner@example.test');
    expect(r.all).not.toContain(solo.users.own!.username);

    const after = await q<{
      must_change_password: boolean;
      status: string;
      locked_until: Date | null;
      failed_login_count: number;
      lock_count_24h: number;
      roles_version: number;
      mfa_enabled: boolean;
      codes: number;
      sessions: number;
      challenges: number;
    }>(
      solo,
      `SELECT u.must_change_password, u.status, u.locked_until, u.failed_login_count, u.lock_count_24h,
              u.roles_version, u.mfa_enabled, coalesce(array_length(u.mfa_recovery_codes_hash, 1), 0) AS codes,
              (SELECT count(*)::int FROM user_session s WHERE s.user_id = u.id AND s.revoked_at IS NULL) AS sessions,
              (SELECT count(*)::int FROM mfa_login_challenge c WHERE c.user_id = u.id) AS challenges
         FROM app_user u WHERE u.id = $1`,
      [solo.users.own!.id],
    );
    expect(after.rows[0]).toEqual({
      must_change_password: true,
      status: 'active',
      locked_until: null,
      failed_login_count: 0,
      lock_count_24h: 0,
      roles_version: before.rows[0]!.roles_version + 1,
      mfa_enabled: true,
      codes: 10,
      sessions: 0,
      challenges: 0,
    });
    const revoked = await q<{ reason: string }>(
      solo,
      `SELECT DISTINCT revoked_reason AS reason FROM user_session WHERE user_id = $1 AND revoked_at = $2`,
      [solo.users.own!.id, fa.clock.now()],
    );
    expect(revoked.rows).toEqual([{ reason: 'password_reset' }]);

    const audit = await q<{
      category: string;
      actor_type: string;
      reason: string;
      after: Record<string, unknown>;
    }>(
      solo,
      `SELECT category, actor_type, reason, after FROM audit_event
        WHERE entity_id = $1 AND action = 'user.password_reset_by_operator'`,
      [solo.users.own!.id],
    );
    expect(audit.rows).toEqual([
      {
        category: 'security',
        actor_type: 'system',
        reason: 'owner forgot the password (test)',
        after: {
          operator: 'ops.test',
          ticketRef: 'VER-PW-1',
          passwordReset: true,
          lockCleared: true,
        },
      },
    ]);
    const mail = await q<{ payload: Record<string, unknown> }>(
      solo,
      `SELECT payload FROM outbox_message WHERE topic = 'staff.email'
          AND payload->>'template' = 'password_reset_by_operator'`,
    );
    expect(mail.rows).toEqual([
      {
        payload: {
          template: 'password_reset_by_operator',
          userIds: [solo.users.own!.id],
          owners: false,
        },
      },
    ]);
  });

  it('sign-in: old password refused; temporary password → 2-step code → change required → change → 2-step still asked', async () => {
    fa.clock.advance(60_000);
    expect((await login(solo, 'own', TEST_PASSWORD)).statusCode).toBe(401);
    const first = await login(solo, 'own', TEMP);
    expect(first.statusCode).toBe(401);
    expect(first.json().code).toBe('MFA_REQUIRED'); // the password alone never opens a session
    const ok = await fa.app.inject({
      method: 'POST',
      url: '/v1/auth/login/mfa',
      payload: { mfaToken: first.json().mfaToken, totpCode: code() },
    });
    expect(ok.statusCode).toBe(200);
    expect(ok.json()).toMatchObject({ mustChangePassword: true, mfaEnabled: true });
    const c = new Client(fa, cookieValue(ok, 'ottimo_sid')!);
    const blocked = await c.get(`${P(solo)}/guests?q=ab`);
    expect(blocked.statusCode).toBe(403);
    expect(blocked.json().code).toBe('PASSWORD_CHANGE_REQUIRED');

    fa.clock.advance(30_000);
    const newPw = 'Quiet-lake-evening-5520';
    const changed = await c.send('POST', '/v1/me/password', {
      currentPassword: TEMP,
      totpCode: code(),
      newPassword: newPw,
    });
    expect(changed.statusCode).toBe(204);
    const c2 = new Client(fa, cookieValue(changed, 'ottimo_sid')!);
    expect((await c2.get('/v1/me')).json()).toMatchObject({ mustChangePassword: false });
    expect((await c2.get(`${P(solo)}/guests?q=ab`)).statusCode).toBe(200);

    fa.clock.advance(30_000);
    const again = await login(solo, 'own', newPw);
    expect(again.statusCode).toBe(401);
    expect(again.json().code).toBe('MFA_REQUIRED');
    expect((await login(solo, 'own', TEMP)).json().code).toBe('UNAUTHENTICATED');
  });

  it('the temporary password is nowhere in audit, outbox, notifications or idempotency rows', async () => {
    for (const t of [solo, lone]) {
      const dump = await q<{ j: string }>(
        t,
        `SELECT coalesce(string_agg(x, ' '), '') AS j FROM (
           SELECT coalesce(before::text, '') || coalesce(after::text, '') || coalesce(reason, '') AS x
             FROM audit_event WHERE organization_id = $1
           UNION ALL SELECT coalesce(payload::text, '') FROM outbox_message WHERE organization_id = $1
           UNION ALL SELECT coalesce(request_hash, '') || coalesce(response_body::text, '') FROM idempotency_key
            WHERE organization_id = $1
           UNION ALL SELECT coalesce(ref_code, '') FROM staff_notification WHERE organization_id = $1) s`,
        [t.organizationId],
      );
      const text = dump.rows[0]!.j;
      expect(text).toContain('VER-PW-1'); // the scan really reads the audit row
      expect(text).not.toContain(TEMP);
      expect(text.toLowerCase()).not.toContain(TEMP.toLowerCase());
    }
  });
});
