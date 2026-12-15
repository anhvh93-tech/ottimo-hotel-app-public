/**
 * Admin command (R5, no HTTP endpoint): set a temporary password for the ONLY owner who forgot the Desk password,
 * when no other active owner can reset it on Desk. Same frame as mfa-operator-reset-cli.ts (SEC 06.33, ESC-027 B).
 * Runs inside the api container (wrapper: scripts/owner-password-reset.sh):
 *   printf '%s\n' "$p" | node dist/admin/owner-password-reset-cli.js \
 *     --username <u> --operator <who> --ticket <ref> --reason "<text>"
 * - The temporary password is read from STDIN: exactly one line, never an argument (it would sit in `ps` and the
 *   shell history). A terminal on stdin is refused: the value is typed on the owner's own machine with `read -rs`
 *   and piped through ssh (product/infra/server/README.md 12.1a), so the operator (or an agent) never sees it.
 * - The password is never printed, logged or audited, whether it passes the policy or not.
 * - Output: ONE line (stdout on success, stderr otherwise) – no username, no full e-mail, no password.
 * - Exit codes: 0 ok · 2 bad arguments / stdin · 3 not found, not an owner, disabled, or another owner can reset
 *   it on Desk · 4 the temporary password breaks the policy · 1 anything else.
 * Uses DATABASE_URL (ottimo_app).
 */
import { SystemClock, type Clock } from '../clock';
import { resolveFileSecrets } from '../config';
import { Database } from '../db/database';
import { createPool } from '../db/pool';
import { assertSafeDbRole } from '../db/startup-checks';
import {
  OPERATOR_FIELD_MAX,
  OwnerResetPolicyError,
  OwnerResetRefusedError,
  resetOwnerPasswordByOperator,
  temporaryPasswordErrors,
  type OwnerResetRefusal,
} from '../modules/identity/public/owner-password-reset';
import { PASSWORD_MAX, PASSWORD_MIN } from '../modules/identity/public/passwords';
// Every audit allowlist, as in the api (no Nest container in this process).
import '../audit-entities';

export const OWNER_RESET_EXIT = { ok: 0, failed: 1, usage: 2, refused: 3, policy: 4 } as const;

const FLAGS = ['username', 'operator', 'ticket', 'reason'] as const;
type Flag = (typeof FLAGS)[number];

export class UsageError extends Error {
  constructor(message: string) {
    super(message);
    this.name = 'UsageError';
  }
}

/** `--name value` pairs, each of the four flags exactly once, nothing else. Messages never repeat a value. */
export function parseOwnerResetArgs(argv: readonly string[]): Record<Flag, string> {
  const out: Partial<Record<Flag, string>> = {};
  for (let i = 0; i < argv.length; i += 2) {
    const a = argv[i] ?? '';
    const name = a.startsWith('--') ? a.slice(2) : '';
    if (!(FLAGS as readonly string[]).includes(name)) {
      throw new UsageError(
        name.includes('=')
          ? 'use "--flag value", not "--flag=value"'
          : 'unknown argument (only --username --operator --ticket --reason; the password comes from stdin)',
      );
    }
    const flag = name as Flag;
    if (out[flag] !== undefined) throw new UsageError(`--${flag} given twice`);
    const v = argv[i + 1];
    if (v === undefined || v.trim() === '' || v.startsWith('--')) {
      throw new UsageError(`--${flag} needs a value`);
    }
    if (v.length > OPERATOR_FIELD_MAX) throw new UsageError(`--${flag} is too long`);
    out[flag] = v;
  }
  for (const f of FLAGS) if (out[f] === undefined) throw new UsageError(`--${f} is required`);
  return out as Record<Flag, string>;
}

/** Hard cap on what is read from stdin (the policy max is 256 characters, up to 4 bytes each, plus a newline). */
const STDIN_MAX_BYTES = PASSWORD_MAX * 4 + 2;

/** The one line on stdin (trailing `\n` / `\r\n` removed). Refuses a terminal, empty input and a second line. */
export async function readPasswordLine(
  stdin: NodeJS.ReadableStream & { isTTY?: boolean },
): Promise<string> {
  if (stdin.isTTY) {
    throw new UsageError(
      'stdin is a terminal – pipe the temporary password in (read -rs on your own machine)',
    );
  }
  const chunks: Buffer[] = [];
  let size = 0;
  for await (const chunk of stdin) {
    const b = Buffer.isBuffer(chunk) ? chunk : Buffer.from(String(chunk), 'utf8');
    size += b.length;
    if (size > STDIN_MAX_BYTES) throw new UsageError('stdin is too long (one line expected)');
    chunks.push(b);
  }
  let text = Buffer.concat(chunks).toString('utf8');
  if (text.endsWith('\n')) text = text.slice(0, -1);
  if (text.endsWith('\r')) text = text.slice(0, -1);
  if (text.includes('\n') || text.includes('\r')) {
    throw new UsageError('stdin must hold exactly one line');
  }
  if (text === '') throw new UsageError('no temporary password on stdin');
  return text;
}

const REFUSAL_TEXT: Record<OwnerResetRefusal, string> = {
  not_found: 'no account with this username',
  not_owner: 'this account is not an owner',
  disabled: 'this account is disabled',
  other_owner:
    'another active owner can reset this password on Desk (Users & roles) – use Desk, not this command',
};

const POLICY_TEXT: Record<string, string> = {
  PASSWORD_TOO_SHORT: `too short (at least ${PASSWORD_MIN} characters)`,
  TOO_LONG: `too long (at most ${PASSWORD_MAX} characters)`,
  PASSWORD_SAME_AS_USERNAME: 'contains the username',
  PASSWORD_TOO_COMMON: 'too common or contains "ottimo"',
};

export interface OwnerResetIo {
  argv: readonly string[];
  stdin: NodeJS.ReadableStream & { isTTY?: boolean };
  out: (line: string) => void;
  err: (line: string) => void;
  /** Injected in tests; else built from DATABASE_URL. */
  db?: Database;
  env?: NodeJS.ProcessEnv;
  clock?: Clock;
}

/** The whole command; returns the exit code. Prints exactly one line. */
export async function runOwnerPasswordReset(io: OwnerResetIo): Promise<number> {
  let args: Record<Flag, string>;
  let password: string;
  try {
    args = parseOwnerResetArgs(io.argv);
    password = await readPasswordLine(io.stdin);
  } catch (e) {
    io.err(`usage: ${e instanceof UsageError ? e.message : 'bad arguments'}`);
    return OWNER_RESET_EXIT.usage;
  }
  let pool: ReturnType<typeof createPool> | undefined;
  try {
    // Policy first: a refused password never reaches the database (checked again inside the reset).
    const policy = temporaryPasswordErrors(password, args.username);
    if (policy.length) throw new OwnerResetPolicyError(policy.map((p) => p.code));
    let db = io.db;
    if (!db) {
      const env = resolveFileSecrets(io.env ?? process.env);
      const url = env.DATABASE_URL ?? '';
      if (!url) throw new Error('DATABASE_URL is required');
      pool = createPool(url, { max: 2 });
      await assertSafeDbRole(pool);
      db = new Database(pool);
    }
    const r = await resetOwnerPasswordByOperator(db, {
      username: args.username,
      operator: args.operator,
      ticketRef: args.ticket,
      reason: args.reason,
      temporaryPassword: password,
      clock: io.clock ?? new SystemClock(),
    });
    io.out(
      `ok: temporary password set, change required at next sign-in, 2-step verification kept, ` +
        `${r.sessionsRevoked} session(s) revoked${r.lockCleared ? ', login lock cleared' : ''}, ` +
        (r.emailMasked
          ? `security e-mail queued to ${r.emailMasked}`
          : 'no e-mail on file – no security e-mail will reach the owner'),
    );
    return OWNER_RESET_EXIT.ok;
  } catch (e) {
    if (e instanceof OwnerResetRefusedError) {
      io.err(`refused: ${REFUSAL_TEXT[e.refusal]}`);
      return OWNER_RESET_EXIT.refused;
    }
    if (e instanceof OwnerResetPolicyError) {
      io.err(
        `policy: temporary password ${e.codes.map((c) => POLICY_TEXT[c] ?? c).join('; ')} – nothing changed`,
      );
      return OWNER_RESET_EXIT.policy;
    }
    // Error name + Postgres code only: a message could quote a value.
    const code = (e as { code?: unknown } | null)?.code;
    io.err(
      `failed: ${e instanceof Error ? e.name : 'error'}${typeof code === 'string' ? ` (${code})` : ''} – nothing changed`,
    );
    return OWNER_RESET_EXIT.failed;
  } finally {
    password = '';
    await pool?.end().catch(() => undefined);
  }
}

if (require.main === module) {
  void runOwnerPasswordReset({
    argv: process.argv.slice(2),
    stdin: process.stdin,
    out: (l) => process.stdout.write(`${l}\n`),
    err: (l) => process.stderr.write(`${l}\n`),
  }).then((code) => process.exit(code));
}
