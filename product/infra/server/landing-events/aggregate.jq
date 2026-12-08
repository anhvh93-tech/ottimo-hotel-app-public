# FB-INV-014 daily counting (DATA spec B1 steps 1–3; SEC FB-R3-SEC-DATA-02/-05/-S1, FB-R5-SEC-DATA-06) – called by
# bin/landing-events-daily.sh, never by hand. Input (jq -R -n): the raw lines of every events file, each file preceded
# by a marker line "#FILE <name>". Arguments: --arg day YYYY-MM-DD (Vietnam day to count), --arg re <regex.jq output>,
# --slurpfile al track-allowlist.json. Output: ONE JSON object, numbers and allowlist constants only:
#   counts        {"event,pos,lang,src,dev": n}  valid signals of `day`
#   valid         sum of counts
#   invalid_pair  lines of `day` whose 5 segments are each allowed but event × pos is not in the allowlist
#   bad_line      lines of `day` that are not a clean signal: a key outside the allowed set (an IP, a port, headers,
#                 TLS, duration… = the Caddy filter is broken), a missing key, another logger, status ≠ 204, method ≠
#                 POST, uri not printable ASCII on one line or not matching the regex (SEC R5-06: never dropped silently)
#   nots          {"<file>": n} lines whose `ts` cannot be read at all (not JSON, no ts, ts not YYYY-MM-DDTHHZ): they
#                 belong to no day, so they are NOT in bad_line (else every daily run would count them again – ARC
#                 FB-R5-ARC-OPS-209-06); the script alerts once per file and count
#   files         {"<file>": {"<Vietnam day>": true, "?": true when a line had no readable ts}}
# Day: ts is UTC truncated to the hour ("2026-12-14T17Z"); + 7 h → the Vietnam day (2026-12-14T16Z → 2026-12-14,
# 2026-12-14T17Z → 2026-12-15). Never reads or prints anything but these fields.
def vnday: try (strptime("%Y-%m-%dT%HZ") | mktime + 25200 | strftime("%Y-%m-%d")) catch null;
def subset($allowed): (keys - $allowed) == [];
# printable ASCII first (ARC FB-R5-ARC-OPS-209-05 (b)): jq's ^/$ match per line, Caddy's RE2 the whole string – a uri
# holding a line break must never pass on its first line.
def clean($re):
  (subset(["level", "ts", "logger", "msg", "request", "bytes_read", "size", "status"]))
  and has("request") and has("status")
  and ((.logger // "http.log.access.events") == "http.log.access.events")
  and (.request | type == "object" and subset(["proto", "method", "host", "uri"]) and has("method") and has("uri"))
  and .status == 204 and .request.method == "POST"
  and (.request.uri | type == "string" and (explode | all(. >= 32 and . <= 126)) and test($re));
$al[0] as $a
| reduce inputs as $l ({file: "", counts: {}, valid: 0, invalid_pair: 0, bad_line: 0, nots: {}, files: {}};
    if ($l | startswith("#FILE ")) then .file = $l[6:] | .files[.file] = (.files[.file] // {})
    elif $l == "" then .
    else
      ($l | try fromjson catch null) as $j
      | (if ($j | type) == "object" and ($j.ts | type) == "string" and ($j.ts | test("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}Z$"))
         then ($j.ts | vnday) else null end) as $d
      | .files[.file][$d // "?"] = true
      | if $d == null then .nots[.file] += 1
        elif $d != $day then .
        elif ($j | clean($re) | not) then .bad_line += 1
        else
          ($j.request.uri | split("/")) as $s
          | if (($a.events[$s[3]] // []) | index([$s[4]])) != null
            then .counts[$s[3:8] | join(",")] += 1 | .valid += 1
            else .invalid_pair += 1 end
        end
    end)
| del(.file)
