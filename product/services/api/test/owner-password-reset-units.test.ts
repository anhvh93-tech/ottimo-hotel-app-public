/**
 * R5 owner-password-reset admin command – the parts that need no database: arguments, stdin, exit codes, the
 * policy pre-check, and "no HTTP endpoint" (the DB path: test/integration/owner-password-reset.test.ts).
 */
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { join } from 'node:path';
import { Readable } from 'node:stream';
import { describe, expect, it } from 'vitest';
import {
  OWNER_RESET_EXIT,
  parseOwnerResetArgs,
  readPasswordLine,
  runOwnerPasswordReset,
} from '../src/admin/owner-password-reset-cli';
import { temporaryPasswordErrors } from '../src/modules/identity/public/owner-password-reset';

const SECRET = 'Calm-pine-morning-4417';
const ARGV = [
  '--username',
  'owner.test',
  '--operator',
  'ops',
  '--ticket',
  'VER-1',
  '--reason',
  'r',
];
const stdin = (s: string | null, tty = false) => {
  const r = Readable.from(s === null ? [] : [Buffer.from(s, 'utf8')]) as Readable & {
    isTTY?: boolean;
  };
  if (tty) r.isTTY = true;
  return r;
};

describe('parseOwnerResetArgs', () => {
  it('the four flags, once each, in any order', () => {
    expect(parseOwnerResetArgs(ARGV)).toEqual({
      username: 'owner.test',
      operator: 'ops',
      ticket: 'VER-1',
      reason: 'r',
    });
    expect(parseOwnerResetArgs([...ARGV.slice(6), ...ARGV.slice(0, 6)]).reason).toBe('r');
  });

  it('refuses unknown, repeated, empty, "=" forms and missing flags without repeating a value', () => {
    const bad: string[][] = [
      [],
      ARGV.slice(0, 6),
      [...ARGV, '--password', SECRET],
      [...ARGV, SECRET],
      [...ARGV.slice(0, 6), `--reason=${SECRET}`],
      [...ARGV, '--ticket', 'VER-2'],
      ['--username', '', ...ARGV.slice(2)],
      ['--username', '--operator', ...ARGV.slice(3)],
      [...ARGV.slice(0, 7), 'x'.repeat(301)],
    ];
    for (const argv of bad) {
      let msg = '';
      try {
        parseOwnerResetArgs(argv);
      } catch (e) {
        msg = (e as Error).message;
        expect((e as Error).name).toBe('UsageError');
      }
      expect(msg, argv.join(' ').slice(0, 40)).not.toBe('');
      expect(msg).not.toContain(SECRET);
    }
  });
});

describe('readPasswordLine', () => {
  it('one line; LF or CRLF removed; spaces inside and at the ends kept', async () => {
    expect(await readPasswordLine(stdin(`${SECRET}\n`))).toBe(SECRET);
    expect(await readPasswordLine(stdin(`${SECRET}\r\n`))).toBe(SECRET);
    expect(await readPasswordLine(stdin(SECRET))).toBe(SECRET);
    expect(await readPasswordLine(stdin(' a b c d e f \n'))).toBe(' a b c d e f ');
  });

  it('refuses a terminal, nothing, an empty line, two lines and an oversized input', async () => {
    for (const s of [
      stdin(`${SECRET}\n`, true),
      stdin(null),
      stdin(''),
      stdin('\n'),
      stdin(`${SECRET}\n${SECRET}\n`),
      stdin(`${SECRET}\rmore`),
      stdin('y'.repeat(5000)),
    ]) {
      await expect(readPasswordLine(s)).rejects.toMatchObject({ name: 'UsageError' });
    }
  });
});

describe('temporaryPasswordErrors (same policy as Desk)', () => {
  it('length, username, "ottimo", well-known passwords; a good one passes', () => {
    expect(temporaryPasswordErrors('Short-1', 'owner.test')[0]?.code).toBe('PASSWORD_TOO_SHORT');
    expect(temporaryPasswordErrors('x'.repeat(257), 'owner.test')[0]?.code).toBe('TOO_LONG');
    expect(temporaryPasswordErrors('Xy-owner.test-77', 'Owner.Test')[0]?.code).toBe(
      'PASSWORD_SAME_AS_USERNAME',
    );
    expect(temporaryPasswordErrors('My-ottimo-place-2026', 'owner.test')[0]?.code).toBe(
      'PASSWORD_TOO_COMMON',
    );
    expect(temporaryPasswordErrors('password1234', 'owner.test')[0]?.code).toBe(
      'PASSWORD_TOO_COMMON',
    );
    expect(temporaryPasswordErrors(SECRET, 'owner.test')).toEqual([]);
  });
});

describe('runOwnerPasswordReset without a database', () => {
  const run = async (argv: string[], input: Readable) => {
    const out: string[] = [];
    const err: string[] = [];
    const code = await runOwnerPasswordReset({
      argv,
      stdin: input,
      out: (l) => out.push(l),
      err: (l) => err.push(l),
      env: {}, // no DATABASE_URL
    });
    return { code, out, err };
  };

  it('exit 2 before anything else; exit 4 before any DB access; exit 1 with no DATABASE_URL – one line each', async () => {
    const usage = await run(ARGV.slice(0, 4), stdin(`${SECRET}\n`));
    expect(usage).toMatchObject({ code: OWNER_RESET_EXIT.usage, out: [] });
    expect(usage.err).toHaveLength(1);

    const policy = await run(ARGV, stdin('Short-1\n'));
    expect(policy.code).toBe(OWNER_RESET_EXIT.policy);
    expect(policy.err).toEqual([
      'policy: temporary password too short (at least 10 characters) – nothing changed',
    ]);

    const failed = await run(ARGV, stdin(`${SECRET}\n`));
    expect(failed.code).toBe(OWNER_RESET_EXIT.failed);
    expect(failed.err).toEqual(['failed: Error – nothing changed']);
    for (const r of [usage, policy, failed]) {
      expect([...r.out, ...r.err].join('\n')).not.toContain(SECRET);
      expect([...r.out, ...r.err].join('\n')).not.toContain('Short-1');
    }
  });

  it('exit codes are the documented ones', () => {
    expect(OWNER_RESET_EXIT).toEqual({ ok: 0, failed: 1, usage: 2, refused: 3, policy: 4 });
  });
});

describe('no HTTP endpoint and no password in arguments', () => {
  const SRC = join(__dirname, '..', 'src');
  const files = (dir: string): string[] =>
    readdirSync(dir).flatMap((f) => {
      const p = join(dir, f);
      return statSync(p).isDirectory() ? files(p) : p.endsWith('.ts') ? [p] : [];
    });

  it('only the admin CLI imports the reset function; no controller does', () => {
    const users = files(SRC)
      .filter((f) => readFileSync(f, 'utf8').includes("/owner-password-reset'"))
      .map((f) => f.slice(SRC.length + 1))
      .sort();
    expect(users).toEqual(['admin/owner-password-reset-cli.ts']);
  });

  it('the wrapper runs the compiled CLI inside the api container with stdin passed through (-T)', () => {
    const sh = readFileSync(join(__dirname, '..', 'scripts', 'owner-password-reset.sh'), 'utf8');
    expect(sh).toMatch(
      /exec \$COMPOSE exec -T api node dist\/admin\/owner-password-reset-cli\.js "\$@"/,
    );
    expect(sh).not.toMatch(/--password/);
  });
});
