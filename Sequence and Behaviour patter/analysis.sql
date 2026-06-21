
-- ============================================================
-- SECTION 6: SEQUENCE & BEHAVIORAL PATTERN DETECTION (FINAL)
-- ============================================================
-- Goal: Among GENUINE_NORMAL cardholders only (excluding the
-- already-explained Facility Code Mismatch group from Section 1),
-- check for impossible cross-zone travel patterns that could
-- indicate card sharing or a new data/system issue.
-- ============================================================


-- ----------------------------------------------------------------
-- 6.1 — First attempt: check ALL genuine cardholders (including
-- the Facility Code Mismatch group) for fast cross-zone jumps
-- ----------------------------------------------------------------

WITH ordered_events AS (
    SELECT 
        CardholderID, Datetime, Zone, Device,
        LAG(Datetime) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS prev_datetime,
        LAG(Zone) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS prev_zone
    FROM genuine_events
)
SELECT 
    CardholderID, prev_zone, Zone AS current_zone,
    prev_datetime, Datetime AS current_datetime,
    (strftime('%s', Datetime) - strftime('%s', prev_datetime)) AS gap_seconds
FROM ordered_events
WHERE prev_zone IS NOT NULL
  AND Zone != prev_zone
  AND (strftime('%s', Datetime) - strftime('%s', prev_datetime)) <= 60
ORDER BY gap_seconds ASC
LIMIT 20;

-- RESULT: Top rows were almost entirely CardholderID 282, with
-- gap_seconds = 0 (prev_datetime identical to current_datetime).
-- This is because the data only stores time to the second, and
-- 282 has multiple rows at the exact same second across different
-- zones (already explained in Section 1 as Facility Code
-- Mismatch). This was just re-surfacing an already-explained
-- finding, not a new one -- led to 6.2.


-- ----------------------------------------------------------------
-- 6.2 — CORRECTED: scope to GENUINE_NORMAL only (excludes the
-- Facility Code Mismatch group), to find genuinely NEW patterns
-- ----------------------------------------------------------------

WITH ordered_events AS (
    SELECT 
        CardholderID, Datetime, Zone, Device, EventClass,
        LAG(Datetime) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS prev_datetime,
        LAG(Zone) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS prev_zone
    FROM genuine_events
    WHERE EventClass = 'GENUINE_NORMAL'
)
SELECT 
    CardholderID, prev_zone, Zone AS current_zone,
    prev_datetime, Datetime AS current_datetime,
    (strftime('%s', Datetime) - strftime('%s', prev_datetime)) AS gap_seconds
FROM ordered_events
WHERE prev_zone IS NOT NULL
  AND Zone != prev_zone
  AND (strftime('%s', Datetime) - strftime('%s', prev_datetime)) <= 60
ORDER BY gap_seconds ASC
LIMIT 60;

-- RESULT: ~58 rows found, with gap_seconds mostly in the 30-60
-- range (not 0 like before). Visual inspection showed the SAME
-- few zone-pairs repeating across many different cardholders:
-- TEG<->ITS, ORG<->COMCB, ICB<->BCB. This pattern -- the same
-- pair repeating across many unrelated people -- suggested a
-- structural cause (e.g. adjacent zones), not random anomalies,
-- and not card sharing. Investigated further in 6.3.


-- ----------------------------------------------------------------
-- 6.3 — Quantify how concentrated the zone-pairs actually are
-- ----------------------------------------------------------------

WITH ordered_events AS (
    SELECT 
        CardholderID, Datetime, Zone,
        LAG(Datetime) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS prev_datetime,
        LAG(Zone) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS prev_zone
    FROM genuine_events
    WHERE EventClass = 'GENUINE_NORMAL'
),
flagged AS (
    SELECT CardholderID, prev_zone, Zone AS curr_zone,
        (strftime('%s', Datetime) - strftime('%s', prev_datetime)) AS gap_seconds
    FROM ordered_events
    WHERE prev_zone IS NOT NULL AND Zone != prev_zone
      AND (strftime('%s', Datetime) - strftime('%s', prev_datetime)) <= 60
)
SELECT 
    CASE WHEN prev_zone < curr_zone THEN prev_zone || '-' || curr_zone 
         ELSE curr_zone || '-' || prev_zone END AS zone_pair,
    COUNT(*) AS occurrences,
    COUNT(DISTINCT CardholderID) AS unique_cardholders
FROM flagged
GROUP BY zone_pair
ORDER BY occurrences DESC;

-- RESULT:
--   ITS-TEG    | 27 occurrences | 27 unique cardholders
--   COMCB-ORG  | 23 occurrences | 12 unique cardholders
--   ITS-TEB    |  3 occurrences |  2 unique cardholders
--   TEB-TEG    |  1 occurrence  |  1 unique cardholder
--   LDC-LTG    |  1 occurrence  |  1 unique cardholder
--   BCB-ICB    |  1 occurrence  |  1 unique cardholder
--
-- 50 of 58 total flagged cases (86%) are JUST 2 zone-pairs:
-- ITS-TEG and COMCB-ORG. This is heavily concentrated, not
-- randomly scattered -- strong evidence of a structural cause
-- rather than card sharing or random anomalies.


-- ----------------------------------------------------------------
-- 6.4 — Inspect the EXACT devices involved in the two dominant
-- zone-pairs, to test the "adjacent zones / shared junction"
-- hypothesis directly
-- ----------------------------------------------------------------

WITH ordered_events AS (
    SELECT 
        CardholderID, Datetime, Zone, Device,
        LAG(Datetime) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS prev_datetime,
        LAG(Zone) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS prev_zone,
        LAG(Device) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS prev_device
    FROM genuine_events
    WHERE EventClass = 'GENUINE_NORMAL'
)
SELECT 
    prev_zone, prev_device, Zone AS curr_zone, Device AS curr_device,
    COUNT(*) AS occurrences
FROM ordered_events
WHERE prev_zone IS NOT NULL AND Zone != prev_zone
  AND (strftime('%s', Datetime) - strftime('%s', prev_datetime)) <= 60
  AND ((prev_zone='TEG' AND Zone='ITS') OR (prev_zone='ITS' AND Zone='TEG')
       OR (prev_zone='ORG' AND Zone='COMCB') OR (prev_zone='COMCB' AND Zone='ORG'))
GROUP BY prev_zone, prev_device, Zone, curr_device
ORDER BY occurrences DESC;

-- RESULT (key rows):
--   TEG JSR-TEG-D3-CR2-2_Wheeler_Entry-2 -> ITS JSR-ITS-D1-CR1-Main_Door_Entry  | 10
--   TEG JSR-TEG-D2-CR1-2_Wheeler_Entry-1 -> ITS JSR-ITS-D1-CR1-Main_Door_Entry  | 6
--   ORG JSR-ORG-D1-CR1-Tripod_01_Entry   -> COMCB JSR-COMCB-D4-CR1-Tripod_02_Entry | 5
--   COMCB JSR-COMCB-D4-CR2-Tripod_02_Exit -> ORG JSR-ORG-D1-CR2-Tripod_01_Exit  | 3
--   (and more similar Entry->Entry / Exit->Exit pairs)
--
-- KEY OBSERVATION: every single pairing is Entry-device ->
-- Entry-device, or Exit-device -> Exit-device. NONE are
-- Entry -> Exit mismatches. This is consistent with one real
-- person's single movement being logged at two adjacent zone
-- readers positioned at a shared physical junction/boundary --
-- not two separate, unrelated access events, and not card
-- sharing (which would show no consistent entry/exit logic).


-- ----------------------------------------------------------------
-- 6.5 — FINAL CHECK: does this same pattern appear in the
-- Facility Code Mismatch group too, or is it unique to genuine
-- cardholders? (sanity check on the theory's scope)
-- ----------------------------------------------------------------

WITH ordered_events AS (
    SELECT 
        CardholderID, Datetime, Zone,
        LAG(Datetime) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS prev_datetime,
        LAG(Zone) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS prev_zone
    FROM genuine_events
    WHERE EventClass = 'GENUINE_FACILITY_CODE_MISMATCH'
)
SELECT 
    CASE WHEN prev_zone < Zone THEN prev_zone || '-' || Zone 
         ELSE Zone || '-' || prev_zone END AS zone_pair,
    COUNT(*) AS occurrences
FROM ordered_events
WHERE prev_zone IS NOT NULL AND Zone != prev_zone
  AND (strftime('%s', Datetime) - strftime('%s', prev_datetime)) <= 60
GROUP BY zone_pair
ORDER BY occurrences DESC
LIMIT 10;

-- RESULT: (run this and confirm) -- if ITS-TEG and ORG-COMCB also
-- appear heavily here, it further supports "these are genuinely
-- adjacent zones" (a structural/physical layout fact, independent
-- of which cardholder group is passing through). If a totally
-- different set of pairs dominates here instead, that would need
-- separate explanation specific to the facility-code group.