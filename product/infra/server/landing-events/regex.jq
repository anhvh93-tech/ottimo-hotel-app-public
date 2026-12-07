# FB-INV-014 (DATA spec A2, SEC FB-R3-SEC-DATA-04 (e)): THE route regex of /e/1/… generated from track-allowlist.json.
# One canonical text: compared character by character with the path_regexp of Caddyfile.landing
# (infra/ci/check-caddy-landing.sh) and used by bin/landing-events-daily.sh. FE-LP scripts/track-regex.mjs must print
# exactly the same text (check-caddy-landing.sh compares it when that script exists). Rule:
#   ^/e/<version>/(<events, JSON key order>)/(<positions, order of first appearance over the events in order>)/
#   (<langs>)/(<srcs>)/(<devs>)$          – on one line, no space
# Every alternative is a literal [a-z0-9_-]{1,40} (no character class, no compression such as q[1-9]).
#   jq -r -f regex.jq track-allowlist.json
def uniq_first: reduce .[] as $x ([]; if any(.[]; . == $x) then . else . + [$x] end);
def alt: map(if type == "string" and test("^[a-z0-9_-]{1,40}$") then . else error("allowlist value not [a-z0-9_-]{1,40}") end)
  | if length == 0 then error("allowlist: empty list") else join("|") end;
if (.version | type) != "number" or (.events | type) != "object" or (.events | length) == 0
   or ([.events[] | type] | any(. != "array")) then error("allowlist: bad shape") else . end
| "^/e/\(.version)/(\(.events | keys_unsorted | alt))/(\([.events[][]] | uniq_first | alt))/(\(.langs | alt))/(\(.srcs | alt))/(\(.devs | alt))$"
