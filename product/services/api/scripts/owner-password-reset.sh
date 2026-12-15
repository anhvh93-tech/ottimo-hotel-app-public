#!/usr/bin/env sh
# Admin command – temporary password for the ONLY owner who forgot the Desk password, when no other active owner
# can reset it on Desk (R5, same frame as mfa-operator-reset.sh / SEC 06.33 / ESC-027 B). There is deliberately no
# HTTP endpoint. The api image only holds dist/, so this wrapper runs the compiled command inside the running api
# container. The temporary password comes from STDIN (one line, typed by the owner with `read -rs` on their own
# machine and piped through ssh – product/infra/server/README.md 12.1a); it is never an argument:
#   printf '%s\n' "$p" | COMPOSE=/opt/ottimo-prod/infra/server/bin/dc \
#     sh services/api/scripts/owner-password-reset.sh \
#     --username <login> --operator <who runs it> --ticket <verification record ref> --reason "<text>"
# Exit codes: 0 ok · 2 bad arguments/stdin · 3 not found / not an owner / another owner can use Desk ·
# 4 password policy · 1 other error.
set -eu
COMPOSE="${COMPOSE:-docker compose}"
# -T: no pseudo-terminal, stdin is passed through to the command (the CLI refuses a terminal on stdin).
# shellcheck disable=SC2086
exec $COMPOSE exec -T api node dist/admin/owner-password-reset-cli.js "$@"
