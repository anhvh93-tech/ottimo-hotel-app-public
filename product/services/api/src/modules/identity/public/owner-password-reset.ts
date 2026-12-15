/**
 * Owner password reset by the server operator (R5, INV request 15/12; same frame as the 2FA reset of SEC 06.33 /
 * ESC-027 B / BR-437 in operator-reset.ts). The ONLY owner forgot the Desk password and no other owner can reset it
 * on Desk. There is NO HTTP endpoint: this function is run on the server through the admin command
 * (`src/admin/owner-password-reset-cli.ts`, wrapper `scripts/owner-password-reset.sh`).
 *
 * The temporary password arrives from stdin (typed by the owner on their own machine with `read -rs`), is checked
 * against the password policy (passwords.ts, V-10), hashed, and NEVER returned, logged, audited or printed.
 *
 * Effect, in ONE transaction:
 * - new argon2id hash, `must_change_password = true` (the temporary-password flag: every endpoint except
 *   changeMyPassword / getMe / logout answers 403 PASSWORD_CHANGE_REQUIRED until the owner picks a new one);
 * - login lock from wrong passwords cleared (counter, temporary lock, hard `locked` status → `active`);
 * - `roles_version + 1` and every session revoked (reason `password_reset`), half-done 2-step logins deleted;
 * - 2-step verification is NOT touched (secret, recovery codes, trusted devices stay) – the next sign-in still asks
 *   for the code;
 * - audit_event security `user.password_reset_by_operator` (operator, ticket reference, reason – no password);
 * - security e-mail `password_reset_by_operator` to the account through the outbox (ids + template only).
 */
import { v7 as uuidv7 } from 'uuid';
import type { Clock } from '../../../clock';
import type { Database, TenantContext } from '../../../db/database';
import { maskEmail } from '../../../shared/email';
import type { FieldError } from '../../../shared/problem';
import { AuditService } from '../../audit/public/audit.service';
import { defineAuditEntity } from '../../audit/public/audit-fields';
import { hashPassword, passwordPolicyErrors } from './passwords';

// Only this command writes these two fields (like `operator` of operator-reset.ts): the api never loads them.
defineAuditEntity('app_user', ['operator', 'lockCleared']);

export const OWNER_PASSWORD_RESET_ACTION = 'user.password_reset_by_operator';
export const OWNER_PASSWORD_RESET_TEMPLATE = 'password_reset_by_operator';

export type OwnerResetRefusal =
  | 'not_found'
  | 'not_owner'
  | 'disabled'
  /** Another active owner can reset this password on Desk (Users & roles). */
  | 'other_owner';

/** The account cannot be reset by this command (CLI exit 3). Never names the user. */
export class OwnerResetRefusedError extends Error {
  constructor(readonly refusal: OwnerResetRefusal) {
    super(refusal);
    this.name = 'OwnerResetRefusedError';
  }
}

/** The temporary password breaks the policy (CLI exit 4). Carries the policy code only, never the value. */
export class OwnerResetPolicyError extends Error {
  constructor(readonly codes: string[]) {
    super(codes.join(','));
    this.name = 'OwnerResetPolicyError';
  }
}

export interface OwnerPasswordResetInput {
  username: string;
  /** Who runs the command – recorded in the audit row. */
  operator: string;
  /** Reference of the off-repo verification record (no personal data in it). */
  ticketRef: string;
  reason: string;
  /** Temporary password (from stdin). Never stored anywhere but as its hash. */
  temporaryPassword: string;
  clock: Clock;
}

export interface OwnerPasswordResetResult {
  userId: string;
  sessionsRevoked: number;
  lockCleared: boolean;
  /** `o***@e***.test`, or null when the account has no e-mail (no notice can be sent). */
  emailMasked: string | null;
}

export const OPERATOR_FIELD_MAX = 300;

/** Policy check of the temporary password (same rules as an owner's reset on Desk). Empty = accepted. */
export function temporaryPasswordErrors(password: string, username: string): FieldError[] {
  return passwordPolicyErrors('temporaryPassword', password, username.trim().toLowerCase());
}

export async function resetOwnerPasswordByOperator(
  db: Database,
  input: OwnerPasswordResetInput,
): Promise<OwnerPasswordResetResult> {
  for (const [k, v] of Object.entries({
    operator: input.operator,
    ticketRef: input.ticketRef,
    reason: input.reason,
  })) {
    if (!v || v.trim().length < 1 || v.length > OPERATOR_FIELD_MAX) {
      throw new Error(`${k} is required (≤ ${OPERATOR_FIELD_MAX})`);
    }
  }
  const username = input.username.trim().toLowerCase();
  const errors = temporaryPasswordErrors(input.temporaryPassword, username);
  if (errors.length) throw new OwnerResetPolicyError(errors.map((e) => e.code));

  const found = await db.entry(async (tx) => {
    const r = await tx.query<{ user_id: string; organization_id: string }>(
      'SELECT user_id, organization_id FROM auth_find_user($1)',
      [username],
    );
    return r.rows[0];
  });
  if (!found) throw new OwnerResetRefusedError('not_found');

  const orgCtx: TenantContext = {
    organizationId: found.organization_id,
    propertyId: null,
    userId: null,
    actorType: 'system',
  };
  // Property of the transaction (outbox row, audit): the first property where the person is owner.
  const ownerProperty = await db.withContext(
    orgCtx,
    async (tx) => {
      const { rows } = await tx.query<{ property_id: string }>(
        `SELECT r.property_id FROM user_property_role r JOIN property p ON p.id = r.property_id
          WHERE r.user_id = $1 AND r.role = 'owner' AND r.revoked_at IS NULL
          ORDER BY p.code LIMIT 1`,
        [found.user_id],
      );
      return rows[0]?.property_id ?? null;
    },
    { readOnly: true },
  );
  if (!ownerProperty) throw new OwnerResetRefusedError('not_owner');

  // Hash outside the transaction (argon2 takes ~50 ms; no row lock held meanwhile).
  const hashed = await hashPassword(input.temporaryPassword);
  const ctx: TenantContext = { ...orgCtx, propertyId: ownerProperty };
  const audit = new AuditService(input.clock, db);

  return db.withContext(ctx, async (tx) => {
    const now = input.clock.now();
    const { rows: users } = await tx.query<{
      id: string;
      status: string;
      locked_until: Date | null;
      failed_login_count: number;
      email: string | null;
    }>(
      `SELECT id, status, locked_until, failed_login_count, email::text AS email
         FROM app_user WHERE id = $1 FOR UPDATE`,
      [found.user_id],
    );
    const u = users[0];
    if (!u) throw new OwnerResetRefusedError('not_found');
    if (u.status === 'disabled') throw new OwnerResetRefusedError('disabled');

    // Owner rows of the person's properties, locked (a concurrent setRoles waits) – then: is there another
    // active, not locked owner holding `owner` on EVERY property where this person has a live role? That owner
    // can reset the password on Desk (users.service assertOwnsEveryProperty), so this command refuses.
    const { rows: props } = await tx.query<{ property_id: string }>(
      `SELECT DISTINCT property_id FROM user_property_role WHERE user_id = $1 AND revoked_at IS NULL`,
      [u.id],
    );
    const propertyIds = props.map((p) => p.property_id);
    const { rows: owners } = await tx.query<{ property_id: string; user_id: string }>(
      `SELECT r.property_id, r.user_id
         FROM user_property_role r JOIN app_user o ON o.id = r.user_id
        WHERE r.property_id = ANY($1::uuid[]) AND r.role = 'owner' AND r.revoked_at IS NULL
          AND r.user_id <> $2 AND o.status = 'active' AND (o.locked_until IS NULL OR o.locked_until <= $3)
        ORDER BY r.property_id, r.user_id
        FOR UPDATE OF r`,
      [propertyIds, u.id, now],
    );
    const byOwner = new Map<string, Set<string>>();
    for (const o of owners) {
      const set = byOwner.get(o.user_id) ?? new Set<string>();
      set.add(o.property_id);
      byOwner.set(o.user_id, set);
    }
    for (const set of byOwner.values()) {
      if (propertyIds.every((p) => set.has(p))) throw new OwnerResetRefusedError('other_owner');
    }

    const lockCleared =
      u.status === 'locked' ||
      (u.locked_until !== null && u.locked_until > now) ||
      u.failed_login_count > 0;
    await tx.query(
      `UPDATE app_user
          SET password_hash = $2, must_change_password = true, password_changed_at = $3,
              failed_login_count = 0, locked_until = NULL, lock_count_24h = 0,
              status = CASE WHEN status = 'locked' THEN 'active' ELSE status END,
              roles_version = roles_version + 1, version = version + 1, updated_at = $3
        WHERE id = $1`,
      [u.id, hashed, now],
    );
    const revoked = await tx.query(
      `UPDATE user_session SET revoked_at = $2, revoked_reason = 'password_reset'
        WHERE user_id = $1 AND revoked_at IS NULL`,
      [u.id, now],
    );
    await tx.query('DELETE FROM mfa_login_challenge WHERE user_id = $1', [u.id]);
    await audit.record(tx, {
      category: 'security',
      action: OWNER_PASSWORD_RESET_ACTION,
      entityType: 'app_user',
      entityId: u.id,
      reason: input.reason,
      after: {
        operator: input.operator,
        ticketRef: input.ticketRef,
        passwordReset: true,
        lockCleared,
      },
    });
    const email = u.email && u.email.trim() !== '' ? u.email : null;
    // Same outbox shape as the other security notices (mfa-store.email): ids + template only; the worker
    // resolves the address at send time. Queued even without an e-mail on file: the dispatcher ends the row as
    // NO_RECIPIENT, which ops-check `email_dead` reports.
    await tx.query(
      `INSERT INTO outbox_message (id, organization_id, property_id, topic, payload, dedupe_key)
       VALUES ($1, $2, $3, 'staff.email', $4, $5)`,
      [
        uuidv7(),
        tx.ctx.organizationId,
        tx.ctx.propertyId,
        JSON.stringify({ template: OWNER_PASSWORD_RESET_TEMPLATE, userIds: [u.id], owners: false }),
        `email:${OWNER_PASSWORD_RESET_TEMPLATE}:${u.id}:${uuidv7()}`,
      ],
    );
    return {
      userId: u.id,
      sessionsRevoked: revoked.rowCount ?? 0,
      lockCleared,
      emailMasked: maskEmail(email),
    };
  });
}
