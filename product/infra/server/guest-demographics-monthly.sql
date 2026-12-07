-- FB-INV-014 part 2 (DATA spec rounds/round-05/fb-inv-014/DATA-spec.md section D): guest demographics by month,
-- AGGREGATE COUNTS ONLY. READ ONLY transaction, rolled back. No column of any guest or reservation row is printed:
-- the output is  month | basis | dimension | value | guests  where guests is a number >= 3 or the text '<3'.
-- Never printed: names, codes (guest, reservation, OTA ref), contact data, ID numbers, dates of birth, exact ages,
-- gender, money of any kind. The results are shown to INV only and are NEVER committed to the repository.
--
-- Run ONLY through the OPS wrapper (bin/guest-demographics.sh – section E of the spec), which passes with psql -v:
--   property    property code, e.g. DLT
--   from_month  first month, YYYY-MM
--   to_month    last month (inclusive), YYYY-MM – at most 24 months after from_month (the wrapper checks)
-- Superuser over the container socket, like the other read-only checks (us155-smoke-counts.sql): RLS is bypassed,
-- so the property filter below is the tenant boundary.
--
-- Who is counted: adults of real stays – the booker of the reservation plus its companions (reservation_guest role
-- 'companion'). Children are NOT counted: their data is encrypted (C3) and they are minors. A stay is real when the
-- reservation is in_house or checked_out (hold, confirmed, cancelled, no_show are excluded).
-- Two bases per month:
--   arrival   guests whose stay ARRIVED in that month;
--   in_house  guests who stayed at least one night in that month (arrival_date < month end AND departure > month start).
-- A person is counted once per month and basis (merged profiles resolved to the surviving profile); when a person has
-- several stays in a month, the attributes of the stay with the latest arrival in that month are used.
-- Dimensions are one-way only (no cross-tabs): total, nationality_group, age_band, stay_type, channel_group, channel,
-- website_source. Age = full years on the first day of the month (in_house) or on the arrival date (arrival), from
-- guest.date_of_birth only; no date of birth → 'unknown'. Nationality = guest.nationality_code only (the encrypted or
-- declaration-only fields of guest_document are not read).
-- Small-cell rule (k = 3): a cell under 3 guests prints '<3'. If exactly one cell of a dimension is under 3, the next
-- smallest cell of that dimension is also printed '<3' (otherwise total minus the others gives it away). If the month
-- total is under 3, only the total row is printed, as '<3'.
\set ON_ERROR_STOP on
BEGIN TRANSACTION READ ONLY;
SET LOCAL statement_timeout = '60s';
SET LOCAL lock_timeout = '5s';

WITH p AS (
  SELECT pr.id AS property_id,
         pr.organization_id,
         to_date(:'from_month' || '-01', 'YYYY-MM-DD') AS m_from,
         (to_date(:'to_month' || '-01', 'YYYY-MM-DD') + interval '1 month')::date AS m_to,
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
  SELECT DISTINCT ON (b.basis, mo.m, pe.person_id)
         b.basis, mo.m, pe.person_id, s.arrival_date, s.stay_type, s.channel_group, s.channel_code,
         s.direct_source, s.direct_sub_source
    FROM person pe
    JOIN stay s ON s.id = pe.reservation_id
    JOIN months mo ON s.arrival_date < mo.m_end AND s.departure_date > mo.m
    CROSS JOIN (VALUES ('arrival'), ('in_house')) AS b(basis)
   WHERE b.basis = 'in_house' OR (s.arrival_date >= mo.m AND s.arrival_date < mo.m_end)
   ORDER BY b.basis, mo.m, pe.person_id, s.arrival_date DESC, s.id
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
           WHEN g.date_of_birth IS NULL THEN 'unknown'
           ELSE (
             SELECT CASE WHEN a < 25 THEN '<25' WHEN a < 35 THEN '25-34' WHEN a < 45 THEN '35-44'
                         WHEN a < 55 THEN '45-54' WHEN a < 65 THEN '55-64' ELSE '65+' END
               FROM (SELECT date_part('year', age(CASE WHEN mp.basis = 'arrival' THEN mp.arrival_date ELSE mp.m END,
                                                  g.date_of_birth))::int AS a) x)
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
  SELECT c.*,
         count(*) FILTER (WHERE c.n < p.k) OVER w AS n_small,
         count(*) OVER w AS n_cells,
         row_number() OVER (PARTITION BY c.basis, c.m, c.dimension
                            ORDER BY (c.n < p.k) DESC, c.n ASC, c.value) AS rk,
         max(c.n) FILTER (WHERE c.dimension = 'total') OVER (PARTITION BY c.basis, c.m) AS month_total,
         p.k
    FROM cells c CROSS JOIN p
  WINDOW w AS (PARTITION BY c.basis, c.m, c.dimension)
), shown AS (
  SELECT r.*,
         -- primary: under k; secondary: the smallest cell at or above k when exactly one cell is under k
         (r.n < r.k OR (r.n_small = 1 AND r.n_cells > 1 AND r.rk = 2)) AS suppressed
    FROM ranked r
   WHERE r.month_total >= r.k OR r.dimension = 'total'
)
SELECT to_char(m, 'YYYY-MM') AS month,
       basis,
       dimension,
       value,
       CASE WHEN suppressed THEN '<3' ELSE n::text END AS guests
  FROM shown
 ORDER BY m, basis, ord, (CASE WHEN suppressed THEN 0 ELSE n END) DESC, value;

ROLLBACK;
