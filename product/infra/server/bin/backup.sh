#!/usr/bin/env bash
# Encrypted backup of one stack, twice a day (SR-BAK-01…03, hosting-plan 7) – systemd timers, as the deploy user:
# production ottimo-backup@ottimo-prod.timer 03:00 + 15:00, staging ottimo-backup.timer 03:30 + 15:30 (Asia/Ho_Chi_Minh).
# v1.0.5 V5-62 (ARC OR-M2 (a), SEC): the second run halves the worst-case loss to 12 h (no WAL archive yet). Both runs
# start the same service, so they share user, umask, `age` recipients and retention. By hand:
# /opt/ottimo/infra/server/bin/backup.sh
#
#   db-<UTC stamp>.dump.age            pg_dump -Fc of the whole database (superuser over the local socket)
#   blobs-<UTC stamp>.tar.age          the encrypted blob volume (ciphertext already; useless without the KEK)
#   purge-journal-<UTC stamp>.csv.age  purge_journal only (ids, no personal data) – re-applied after a restore
#                                      (SR-BAK-06), so it is kept longer than the rest (40 days)
#   counts-<UTC stamp>.txt.age         row counts + money totals (infra/server/backup-counts.sql) read in the SAME
#                                      snapshot as the dump – the restore drill must find exactly these numbers
#   privacy-notice-<UTC stamp>.log.age state/privacy-notice.log (publish-privacy-notice.sh: operator ids, landing tags,
#                                      page hashes – no guest data), the source deploy-landing.sh compares privacy page
#                                      bytes with (ARC FB-R3-ARC-OPS-CWD-02). Only when the stack has the file.
#   landing-daily-<UTC stamp>.tar.age  state/landing-events/ – FB-INV-014 daily counting totals (CSV, numbers only; the
#                                      raw /e/ log is never backed up). Only when the stack has them.
#   <file>.sha256                      checksum of the encrypted file
# Every file is encrypted with `age` to the PUBLIC key(s) in $OTTIMO_HOME/backup/recipients.txt (SR-BAK-02). The
# private key never lives on this server (INV + OPS password manager) – so nothing here can read a backup, and the
# script refuses to write anything unencrypted. KEK/secrets are NOT in any backup (SR-KEY-10).
# Retention (SR-BAK-03 hard cap 35 days), by the age of the UTC stamp in seconds, applied at the end of every run:
# everything < 7 days (14 sets), the sets stamped on a Sunday (UTC) < WEEKLY_KEEP_DAYS = 33 days, purge-journal < 40
# days (SR-BAK-06, ids only), nothing else. 33, not 35: a file is only removed by the next run, 12 h later, so even
# with two runs missed in a row no file outlives 35 days (33 d + 3 × 12 h). A missed run is an ops-check FAIL (14 h).
# Off-site copy (SR-BAK-04, R3 v1.0): a machine of INV/OPS PULLS $BACKUP_DIR read-only (rrsync forced command,
# bootstrap-vps.sh --backup-pull-key; infra/server/bin/pull-backups.sh on that machine); this server cannot reach it.
# Stack: OTTIMO_HOME or the home this copy belongs to; backups of /opt/ottimo-prod go to /var/backups/ottimo-prod.
set -Eeuo pipefail

here=$(cd "$(dirname "$0")" && pwd)
if [ -z "${OTTIMO_HOME:-}" ] && [ -f "$here/../../../.ottimo-home" ]; then OTTIMO_HOME=$(cd "$here/../../.." && pwd); fi
OTTIMO_HOME="${OTTIMO_HOME:-/opt/ottimo}"
export OTTIMO_HOME
BACKUP_DIR="${BACKUP_DIR:-/var/backups/$(basename "$OTTIMO_HOME")}"
counts_sql="$here/../backup-counts.sql"
recipients="$OTTIMO_HOME/backup/recipients.txt"
state="$OTTIMO_HOME/state"

log() {
  echo "[backup $(date -u +%Y-%m-%dT%H:%M:%SZ)] $*"
  logger -t ottimo-backup -- "$*" 2>/dev/null || true
}
die() { log "FAIL: $*"; exit 1; }
dc() { "$here/dc" "$@"; }

command -v age >/dev/null || die "age is not installed (apt install age)"
[ -s "$recipients" ] || die "$recipients missing – add the age PUBLIC key(s) (age1…), never a private key"
if grep -q 'AGE-SECRET-KEY' "$recipients"; then die "$recipients contains a PRIVATE key – remove it from this server"; fi
[ -r "$state/current_tag" ] || die "nothing deployed yet"

umask 077
mkdir -p "$BACKUP_DIR" "$state"
exec 9>"$state/backup.lock"
flock -n 9 || die "another backup is running"

stamp=$(date -u +%Y%m%dT%H%M%SZ)
tmp="$BACKUP_DIR/.tmp-$stamp"
mkdir -p "$tmp"
trap 'rm -rf "$tmp"' EXIT

encrypt_to() { # name – stdin → $tmp/<name>.age (kept only if the whole pipeline succeeded: publish)
  age --encrypt --recipients-file "$recipients" -o "$tmp/$1.age"
}
publish() { # name – checksum + atomic move into $BACKUP_DIR
  local name="$1"
  [ -s "$tmp/$name.age" ] || die "$name: empty output"
  (cd "$tmp" && sha256sum "$name.age" > "$name.age.sha256")
  mv "$tmp/$name.age" "$tmp/$name.age.sha256" "$BACKUP_DIR/"
}

# 1. database – custom format (pg_restore can restore selectively); pipefail catches a pg_dump error.
#    A read-only REPEATABLE READ transaction exports its snapshot; the counts are read inside it and pg_dump uses the
#    same snapshot (--snapshot), so the numbers describe exactly what is in the dump.
[ -r "$counts_sql" ] || die "missing $counts_sql"
coproc PSQL { dc exec -T postgres sh -c 'psql -X -q -tA -F " " -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB"' 2>&1; }
# Keep the pid now: bash unsets PSQL_PID once the coprocess has exited, and psql may exit right after `\q` – a later
# "$PSQL_PID" under `set -u` would then stop the backup ("unbound variable", seen in the stub test).
psql_in=${PSQL[1]:-}; psql_out=${PSQL[0]:-}; psql_pid=${PSQL_PID:-}
[ -n "$psql_pid" ] && [ -n "$psql_in" ] && [ -n "$psql_out" ] || die "psql did not start (docker compose / postgres)"
printf '%s\n' 'BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;' 'SELECT pg_export_snapshot();' >&"$psql_in"
read -r -t 60 snap <&"$psql_out" || die "no snapshot from psql"
[[ "$snap" =~ ^[0-9A-F-]+$ ]] || die "unexpected snapshot id"
{ grep -v '^--' "$counts_sql"; printf '%s\n' "SELECT 'end-of-counts', 0;"; } >&"$psql_in"
: > "$tmp/counts-$stamp.txt"
while read -r -t 60 line <&"$psql_out"; do
  [ "$line" = "end-of-counts 0" ] && break
  [[ "$line" =~ ^[a-z_]+\ -?[0-9]+$ ]] || die "counts query failed"
  echo "$line" >> "$tmp/counts-$stamp.txt"
done
[ "$(wc -l < "$tmp/counts-$stamp.txt")" -ge 10 ] || die "counts incomplete"
dc exec -T postgres sh -c "pg_dump -U \"\$POSTGRES_USER\" -d \"\$POSTGRES_DB\" --snapshot=$snap --format=custom --compress=6" \
  | encrypt_to "db-$stamp.dump" || die "pg_dump"
printf '%s\n' 'COMMIT;' '\q' >&"$psql_in"
wait "$psql_pid" 2>/dev/null || true
encrypt_to "counts-$stamp.txt" < "$tmp/counts-$stamp.txt"
rm -f "$tmp/counts-$stamp.txt"
publish "db-$stamp.dump"
publish "counts-$stamp.txt"
log "database dumped (counts read in the dump snapshot)"

# 2. purge_journal separately (SR-BAK-06): what was deleted after a backup must be deleted again after a restore.
dc exec -T postgres sh -c 'psql -X -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB"' \
  <<<'COPY (SELECT * FROM purge_journal ORDER BY purged_at) TO STDOUT WITH (FORMAT csv, HEADER)' \
  | encrypt_to "purge-journal-$stamp.csv" || die "purge_journal export"
publish "purge-journal-$stamp.csv"

# 3. blob volume – read by a throw-away container of the api image (runs as `node`, owner of the volume).
dc run --rm --no-deps -T --entrypoint tar api -C /var/lib/ottimo/blobs -cf - . \
  | encrypt_to "blobs-$stamp.tar" || die "blob archive"
publish "blobs-$stamp.tar"
log "blobs archived"

# 4. state/privacy-notice.log (ARC CWD-02): a server rebuilt from this backup has the privacy_notice_version rows in
#    the database; without the log, deploy-landing.sh would treat every version as "not published yet" and let other
#    page bytes of a published version through. No file = no notice version published on this stack yet.
if [ -s "$state/privacy-notice.log" ]; then
  encrypt_to "privacy-notice-$stamp.log" < "$state/privacy-notice.log" || die "privacy-notice.log"
  publish "privacy-notice-$stamp.log"
  log "privacy-notice.log saved ($(wc -l < "$state/privacy-notice.log" | tr -d ' ') lines)"
else
  log "no state/privacy-notice.log on this stack (no notice version published here yet) – nothing to save"
fi

# 4b. FB-INV-014 daily counting totals (state/landing-events/*.csv: dates, allowlist constants and counts only – no
#     personal data; DATA spec B2 "kept, backed up"). The raw /e/ log (landing-events volume) is NEVER backed up (SEC
#     FB-R3-SEC-DATA-06). No directory = counting never ran on this stack.
le_files=()
for f in landing-daily.csv landing-daily-flags.csv landing-daily-done.txt; do [ -f "$state/landing-events/$f" ] && le_files+=("$f"); done
if [ "${#le_files[@]}" -gt 0 ]; then
  tar -C "$state/landing-events" -cf - -- "${le_files[@]}" \
    | encrypt_to "landing-daily-$stamp.tar" || die "landing-events totals"
  publish "landing-daily-$stamp.tar"
  log "landing-events daily totals saved"
fi

# 5. retention by age in seconds (header): < 7 days everything; Sunday (UTC) sets < 33 days; purge-journal < 40 days.
#    A name without a full stamp is not ours and is left alone.
DAY=86400 DAILY_KEEP_DAYS=7 WEEKLY_KEEP_DAYS=33 JOURNAL_KEEP_DAYS=40
now=$(date -u +%s)
shopt -s nullglob
for f in "$BACKUP_DIR"/db-*.age "$BACKUP_DIR"/blobs-*.age "$BACKUP_DIR"/counts-*.age "$BACKUP_DIR"/purge-journal-*.age \
  "$BACKUP_DIR"/privacy-notice-*.age "$BACKUP_DIR"/landing-daily-*.age; do
  base=$(basename "$f")
  [[ "$base" =~ -([0-9]{4})([0-9]{2})([0-9]{2})T([0-9]{2})([0-9]{2})([0-9]{2})Z\. ]] || continue
  t=$(date -u -d "${BASH_REMATCH[1]}-${BASH_REMATCH[2]}-${BASH_REMATCH[3]} ${BASH_REMATCH[4]}:${BASH_REMATCH[5]}:${BASH_REMATCH[6]}" \
    +%s 2>/dev/null) || continue
  age=$(( now - t ))
  keep=0
  case "$base" in
    purge-journal-*) [ "$age" -lt $((JOURNAL_KEEP_DAYS * DAY)) ] && keep=1 ;;
    *)
      if [ "$age" -lt $((DAILY_KEEP_DAYS * DAY)) ]; then keep=1
      elif [ "$age" -lt $((WEEKLY_KEEP_DAYS * DAY)) ] && [ "$(date -u -d "@$t" +%u)" = "7" ]; then keep=1
      fi ;;
  esac
  if [ "$keep" -eq 0 ]; then rm -f "$f" "$f.sha256"; log "retention: removed $base"; fi
done

date -u +%Y-%m-%dT%H:%M:%SZ > "$state/backup.last_ok"
files=("$BACKUP_DIR"/*.age)
log "OK: ${#files[@]} encrypted files in $BACKUP_DIR"
