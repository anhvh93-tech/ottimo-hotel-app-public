# FB-INV-014 (DATA spec A2, SEC FB-R3-SEC-DATA-04 (e)): the route regex of /e/1/… built from track-allowlist.json –
# the jq twin of FE-LP's apps/landing-web/scripts/track-regex.mjs (THE generator), so that the server can rebuild it
# without node. infra/ci/check-caddy-landing.sh proves all three equal, character by character: this output,
# `node track-regex.mjs`, and the path_regexp of Caddyfile.landing. Same rule as track-regex.mjs:
#   ^/e/<version>/(<event keys>)/(<positions>)/(<langs>)/(<srcs>)/(<devs>)$, lists in JSON order; a run q1 … q12 in a
#   list is written q[1-9]|q1[0-2]; every value must be a lower-case constant [a-z0-9_-]+.
#   jq -r -f regex.jq track-allowlist.json
def alt:
  if any(.[]; type != "string" or (test("^[a-z0-9_-]+$") | not)) then error("track-allowlist: a value is not a lower-case constant") else . end
  | . as $v | ([range(1; 13) | "q\(.)"]) as $qs | ($v | index(["q1"])) as $at
  | if $at != null and $v[$at:$at + 12] == $qs and ($v | index(["q13"])) == null
    then ($v[:$at] + ["q[1-9]", "q1[0-2]"] + $v[$at + 12:]) | join("|")
    else $v | join("|") end;
if .version != 1 then error("track-allowlist version \(.version) ≠ 1") else . end
| "^/e/\(.version)/(\(.events | keys_unsorted | alt))/(\(.positions | alt))/(\(.langs | alt))/(\(.srcs | alt))/(\(.devs | alt))$"
