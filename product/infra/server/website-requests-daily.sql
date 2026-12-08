-- FB-INV-014 (DATA spec rounds/round-05/fb-inv-014/DATA-spec.md B3 line 6, E2 task 6; ARC FB-R5-ARC-OPS-209-07):
-- number of website booking requests RECEIVED in Desk per Vietnam day (created_at, Asia/Ho_Chi_Minh), one property.
-- READ ONLY, COUNTS ONLY: no column of any row is ever selected – the output is `YYYY-MM-DD|<n>`, one row per day of
-- the range, 0 for a day without request. Run ONLY through infra/server/bin/website-requests-daily.sh (role
-- ottimo_readonly, default_transaction_read_only, psql -X, guard row first), which passes with psql -v:
--   property   property code, e.g. DLT (wrapper regex ^[A-Z0-9]{2,8}$)
--   from_day   first Vietnam day, YYYY-MM-DD
--   to_day     last Vietnam day, YYYY-MM-DD (to_day ≥ from_day, at most 62 days)
-- Not counted (OPS assumption, report §23.9):
--   status = 'spam'                                  – the T19 spam bin, never shown as a request to answer;
--   decline_reason_code = 'erased_on_request'        – the US-155 production smoke ("TEST OTTIMO", README 12.3 step 8)
--                                                      ends exactly so (WR8 erase). The schema has no test marker
--                                                      once a row is erased, so a real guest's erase request is
--                                                      left out too (rare; the number is then 1 lower).
\set ON_ERROR_STOP on
BEGIN TRANSACTION READ ONLY;
SET LOCAL statement_timeout = '30s';
SET LOCAL lock_timeout = '5s';

-- Guard: exactly one property with this code, valid days, at most 62 days. count(*) keeps the divisor out of
-- plan-time constant folding; \gset prints nothing; a division by zero stops the run before the count.
SELECT 1 / (CASE WHEN count(*) = 1
                  AND :'from_day' ~ '^20[0-9]{2}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$'
                  AND :'to_day' ~ '^20[0-9]{2}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$'
                  AND :'to_day' >= :'from_day'
                 THEN 1 ELSE 0 END) AS ok
  FROM property WHERE code = :'property'
\gset guard_
SELECT 1 / (CASE WHEN (:'to_day')::date - (:'from_day')::date BETWEEN 0 AND 61 THEN 1 ELSE 0 END) AS ok
\gset guard2_

WITH p AS (
  SELECT id AS property_id FROM property WHERE code = :'property'
), d AS (
  SELECT g::date AS day FROM generate_series((:'from_day')::date, (:'to_day')::date, interval '1 day') AS g
)
SELECT to_char(d.day, 'YYYY-MM-DD'),
       (SELECT count(*)
          FROM website_booking_request r, p
         WHERE r.property_id = p.property_id
           AND r.created_at >= (d.day::timestamp AT TIME ZONE 'Asia/Ho_Chi_Minh')
           AND r.created_at < ((d.day + 1)::timestamp AT TIME ZONE 'Asia/Ho_Chi_Minh')
           AND r.status <> 'spam'
           AND r.decline_reason_code IS DISTINCT FROM 'erased_on_request')
  FROM d
 ORDER BY d.day;

ROLLBACK;
