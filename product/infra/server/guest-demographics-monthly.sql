-- FB-INV-014 part 2 (DATA spec rounds/round-05/fb-inv-014/DATA-spec.md section D): guest demographics by month,
-- AGGREGATE COUNTS ONLY. READ ONLY transaction, rolled back. No column of any guest or reservation row is printed:
-- the output is  month | basis | dimension | value | guests  where guests is a number >= 3, except a month total
-- under 3, which prints '<3'. Never printed: names, codes (guest, reservation, OTA ref), contact data, ID numbers,
-- dates of birth, exact ages, gender, money of any kind. The results are shown to INV only and are NEVER committed to
-- the repository, Drive, email or a subagent (SEC FB-R5-SEC-DATA-02).
--
-- Run ONLY through the OPS wrapper (bin/guest-demographics.sh – section E of the spec), which passes with psql -X -v:
--   property    property code, e.g. DLT (wrapper regex ^[A-Z0-9]{2,8}$)
--   from_month  first month, YYYY-MM
--   to_month    last month (inclusive), YYYY-MM – at most 24 months including from_month
--   basis       in_house | arrival – ONE basis per run (default in_house when the variable is not set)
-- The guard statement below re-checks all four and stops the run (division by zero + ON_ERROR_STOP, exit != 0,
-- nothing else printed) unless exactly one property has that code and every parameter is valid.
-- Run as ottimo_readonly (BYPASSRLS, NOLOGIN, SET ROLE by the wrapper) in a READ ONLY transaction, behind the guard
-- row; RLS is bypassed, so the property filter below is the tenant boundary.
--
-- Who is counted: people aged 16 or more of real stays – the booker of the reservation plus its companions
-- (reservation_guest role 'companion'). Children (role 'child') are NOT read: their data is encrypted (C3). A profile
-- whose date of birth gives an age under 16 on the reference date is excluded from EVERY dimension, total included
-- (R-CON-05; SEC FB-R5-SEC-DATA-03). A stay is real when the reservation is in_house or checked_out (hold,
-- confirmed, cancelled, no_show are excluded).
-- Basis (one per run, never two in one output – SEC FB-R5-SEC-DATA-01 (c)):
--   arrival   guests whose stay ARRIVED in that month;
--   in_house  guests who stayed at least one night in that month (arrival_date < month end AND departure > month start).
-- A person is counted once per month (merged profiles resolved to the surviving profile); when a person has several
-- stays in a month, the attributes of the stay with the latest arrival in that month are used.
-- Dimensions are one-way only (no cross-tabs): total, nationality_group, age_band, stay_type, channel_group, channel,
-- website_source. Reference date = first day of the month (in_house) or the arrival date (arrival).
-- Age band: full years on the reference date, from guest.date_of_birth, ONLY for profiles with crm_consent =
-- 'granted' (purpose P05 "segmentation"); every other profile is 'unknown' (SEC FB-R5-SEC-DATA-03, ESC-053 option A).
-- Nationality = guest.nationality_code only (the encrypted or declaration-only fields of guest_document are not read).
-- website_source is printed only when the month's channel cell 'direct:website' is printed on its own (not inside
-- other_small); otherwise the whole website_source dimension is dropped for that month (SEC R5-01 fix 3).
-- Small-cell rule (k = 3), "merge, never hide" (SEC FB-R5-SEC-DATA-01): within each dimension the cells are sorted
-- ascending; every cell under 3 is merged, then the next smallest cells are added until the merged sum is >= 3. The
-- merged cells print as ONE row value = 'other_small' (their names are never printed), last in the dimension. A
-- dimension with no cell under 3 merges nothing. If the month total is under 3, only the total row is printed, as '<3'.
\set ON_ERROR_STOP on
\if :{?basis}
\else
\set basis in_house
\endif
BEGIN TRANSACTION READ ONLY;
SET LOCAL statement_timeout = '60s';
SET LOCAL lock_timeout = '5s';

-- Guard (SEC FB-R5-SEC-DATA-02 (b)): exactly one property with this code, valid basis and month range. count(*)
-- keeps the divisor out of plan-time constant folding. The result goes to psql variables (\gset), so it prints
-- nothing; on failure the division by zero stops the run before the report query.
SELECT 1 / (CASE WHEN count(*) = 1
                  AND :'basis' IN ('in_house', 'arrival')
                  AND :'from_month' ~ '^20[0-9]{2}-(0[1-9]|1[0-2])$'
                  AND :'to_month' ~ '^20[0-9]{2}-(0[1-9]|1[0-2])$'
                  AND :'to_month' >= :'from_month'
                  AND (substr(:'to_month', 1, 4)::int * 12 + substr(:'to_month', 6, 2)::int)
                    - (substr(:'from_month', 1, 4)::int * 12 + substr(:'from_month', 6, 2)::int) < 24
                 THEN 1 ELSE 0 END) AS ok
  FROM property WHERE code = :'property'
\gset guard_

WITH p AS (
  SELECT pr.id AS property_id,
         pr.organization_id,
         to_date(:'from_month' || '-01', 'YYYY-MM-DD') AS m_from,
         (to_date(:'to_month' || '-01', 'YYYY-MM-DD') + interval '1 month')::date AS m_to,
         :'basis'::text AS basis,
         3 AS k
    FROM property pr
   WHERE pr.code = :'property'
), months AS (
  SELECT gs::date AS m, (gs + interval '1 month')::date AS m_end
    FROM p, generate_series(p.m_from, p.m_to - interval '1 month', interval '1 month') AS gs
), stay AS (
  SELECT r.id, r.arrival_date, r.departure_date, r.stay_type, r.direct_source, r.direct_sub_source,
         r.booker_guest_id, c.channel_group, c.code AS channel_code
    FROM reservation r
    JOIN p ON r.property_id = p.property_id
    JOIN channel c ON c.property_id = r.property_id AND c.id = r.channel_id
   WHERE r.status IN ('in_house', 'checked_out')
     AND r.arrival_date < p.m_to
     AND r.departure_date > p.m_from
), person_stay AS (
  SELECT s.id AS reservation_id, s.booker_guest_id AS guest_id FROM stay s
  UNION
  SELECT rg.reservation_id, rg.guest_id
    FROM reservation_guest rg
    JOIN stay s ON s.id = rg.reservation_id
   WHERE rg.role = 'companion' AND rg.removed_at IS NULL AND rg.guest_id IS NOT NULL
), person AS (
  -- surviving profile of a merge (one level, as the Desk merge writes it)
  SELECT ps.reservation_id, coalesce(g.merged_into_id, g.id) AS person_id
    FROM person_stay ps
    JOIN p ON true
    JOIN guest g ON g.organization_id = p.organization_id AND g.id = ps.guest_id
), month_person AS (
  -- one basis only: in_house = any night in the month; arrival = arrived in the month
  SELECT DISTINCT ON (mo.m, pe.person_id)
         p.basis, mo.m, pe.person_id, s.arrival_date, s.stay_type, s.channel_group, s.channel_code,
         s.direct_source, s.direct_sub_source,
         CASE WHEN p.basis = 'arrival' THEN s.arrival_date ELSE mo.m END AS ref_date
    FROM person pe
    JOIN stay s ON s.id = pe.reservation_id
    JOIN months mo ON s.arrival_date < mo.m_end AND s.departure_date > mo.m
    CROSS JOIN p
   WHERE p.basis = 'in_house' OR (s.arrival_date >= mo.m AND s.arrival_date < mo.m_end)
   ORDER BY mo.m, pe.person_id, s.arrival_date DESC, s.id
), attrs AS (
  SELECT mp.basis, mp.m,
         CASE
           WHEN g.nationality_code IS NULL THEN 'unknown'
           WHEN g.nationality_code IN ('VN', 'RU', 'KR', 'CN') THEN g.nationality_code
           WHEN g.nationality_code IN ('BY', 'KZ', 'UA', 'UZ', 'KG', 'AM', 'AZ', 'GE', 'MD', 'TJ', 'TM') THEN 'eeca_other'
           WHEN g.nationality_code IN ('JP', 'TW', 'HK', 'MO', 'SG', 'MY', 'TH', 'ID', 'PH', 'KH', 'LA', 'MM', 'BN',
                                       'TL', 'IN', 'MN', 'IL', 'AE', 'TR') THEN 'asia_other'
           WHEN g.nationality_code IN ('DE', 'FR', 'GB', 'IT', 'ES', 'NL', 'BE', 'CH', 'AT', 'SE', 'NO', 'DK', 'FI',
                                       'PL', 'CZ', 'IE', 'PT', 'GR', 'HU', 'RO', 'BG', 'SK', 'SI', 'HR', 'RS', 'EE',
                                       'LV', 'LT', 'LU', 'IS') THEN 'europe'
           WHEN g.nationality_code IN ('US', 'CA', 'MX', 'BR', 'AR', 'CL', 'CO', 'PE') THEN 'americas'
           WHEN g.nationality_code IN ('AU', 'NZ') THEN 'oceania'
           ELSE 'other'
         END AS nationality_group,
         CASE
           -- P05 only (SEC FB-R5-SEC-DATA-03): no consent or no date of birth -> unknown
           WHEN g.date_of_birth IS NULL OR g.crm_consent <> 'granted' THEN 'unknown'
           ELSE (
             SELECT CASE WHEN a < 25 THEN '<25' WHEN a < 35 THEN '25-34' WHEN a < 45 THEN '35-44'
                         WHEN a < 55 THEN '45-54' WHEN a < 65 THEN '55-64' ELSE '65+' END
               FROM (SELECT date_part('year', age(mp.ref_date, g.date_of_birth))::int AS a) x)
         END AS age_band,
         mp.stay_type,
         mp.channel_group,
         CASE
           WHEN mp.channel_group = 'direct' THEN 'direct:' || coalesce(mp.direct_source, 'unknown')
           ELSE mp.channel_group || ':' || mp.channel_code
         END AS channel,
         CASE WHEN mp.direct_source = 'website' THEN coalesce(mp.direct_sub_source, 'unknown') END AS website_source
    FROM month_person mp
    JOIN p ON true
    JOIN guest g ON g.organization_id = p.organization_id AND g.id = mp.person_id
   -- under 16 on the reference date: out of every dimension, total included (exclusion only, produces no output)
   WHERE g.date_of_birth IS NULL OR age(mp.ref_date, g.date_of_birth) >= interval '16 years'
), cells AS (
  SELECT basis, m, 0 AS ord, 'total' AS dimension, 'all' AS value, count(*) AS n FROM attrs GROUP BY basis, m
  UNION ALL
  SELECT basis, m, 1, 'nationality_group', nationality_group, count(*) FROM attrs GROUP BY basis, m, nationality_group
  UNION ALL
  SELECT basis, m, 2, 'age_band', age_band, count(*) FROM attrs GROUP BY basis, m, age_band
  UNION ALL
  SELECT basis, m, 3, 'stay_type', stay_type, count(*) FROM attrs GROUP BY basis, m, stay_type
  UNION ALL
  SELECT basis, m, 4, 'channel_group', channel_group, count(*) FROM attrs GROUP BY basis, m, channel_group
  UNION ALL
  SELECT basis, m, 5, 'channel', channel, count(*) FROM attrs GROUP BY basis, m, channel
  UNION ALL
  SELECT basis, m, 6, 'website_source', website_source, count(*) FROM attrs
   WHERE website_source IS NOT NULL GROUP BY basis, m, website_source
), ranked AS (
  -- SEC FB-R5-SEC-DATA-01 replacement: cells ascending, before_n = sum of the smaller cells of the same dimension
  SELECT c.*, p.k,
         max(c.n) FILTER (WHERE c.dimension = 'total') OVER (PARTITION BY c.basis, c.m) AS month_total,
         count(*) FILTER (WHERE c.n < p.k) OVER (PARTITION BY c.basis, c.m, c.dimension) AS n_small,
         coalesce(sum(c.n) OVER (PARTITION BY c.basis, c.m, c.dimension ORDER BY c.n, c.value
                                 ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING), 0) AS before_n
    FROM cells c CROSS JOIN p
), merged AS (
  SELECT r.*, (r.dimension <> 'total' AND r.n_small > 0 AND (r.n < r.k OR r.before_n < r.k)) AS is_merged
    FROM ranked r
   WHERE r.month_total >= r.k OR r.dimension = 'total'
), website_ok AS (
  -- months where the channel cell direct:website is printed on its own (SEC R5-01 fix 3)
  SELECT basis, m FROM merged WHERE dimension = 'channel' AND value = 'direct:website' AND NOT is_merged
), kept AS (
  SELECT mg.* FROM merged mg
   WHERE mg.dimension <> 'website_source'
      OR EXISTS (SELECT 1 FROM website_ok w WHERE w.basis = mg.basis AND w.m = mg.m)
), shown AS (
  SELECT basis, m, ord, dimension, value, n, (dimension = 'total' AND n < k) AS suppressed, false AS is_other
    FROM kept WHERE NOT is_merged
  UNION ALL
  SELECT basis, m, ord, dimension, 'other_small', sum(n), false, true
    FROM kept WHERE is_merged GROUP BY basis, m, ord, dimension
)
SELECT to_char(m, 'YYYY-MM') AS month,
       basis,
       dimension,
       value,
       CASE WHEN suppressed THEN '<3' ELSE n::text END AS guests
  FROM shown
 ORDER BY m, ord, is_other, n DESC, value;

ROLLBACK;
