-- ============================================================
-- SECURITY BADGE EVENT ANALYSIS
-- SECTION 1: NOISE vs SIGNAL CLASSIFICATION (FINAL VERSION)
-- ============================================================
-- Goal: Of 31,576 raw denials, figure out how many are real,
-- human-relevant denials vs system-generated noise, BEFORE
-- calculating any impact (time lost, cost, risk) in later sections.
-- ============================================================


-- ----------------------------------------------------------------
-- 1.1 — Add a classification column
-- ----------------------------------------------------------------

ALTER TABLE badge_events ADD COLUMN EventClass TEXT;


-- ----------------------------------------------------------------
-- 1.2 — INVESTIGATION A: CardholderID '0'
-- ----------------------------------------------------------------
-- Check 1: denial reason
SELECT DenialReason, COUNT(*) 
FROM badge_events 
WHERE CardholderID = '0' 
GROUP BY DenialReason;
-- RESULT: 23,552 Invalid Card Format, 214 Invalid Badge, 61 Invalid Facility Code
-- (overwhelmingly "Invalid Card Format")

-- Check 2: device concentration
SELECT Device, COUNT(*) AS events
FROM badge_events
WHERE CardholderID = '0'
GROUP BY Device
ORDER BY events DESC
LIMIT 5;
-- RESULT: JSR-LTG-D27-CR1-Tripod_10_Entry = 23,567 (98.9% of all ID 0 events)

-- Check 3: does any other cardholder ever use that device?
SELECT 
    CASE WHEN CardholderID='0' THEN 'ID_0' ELSE 'EVERYONE_ELSE' END AS who,
    COUNT(*) AS total_attempts,
    COUNT(DISTINCT CardholderID) AS unique_cardholders
FROM badge_events
WHERE Device = 'JSR-LTG-D27-CR1-Tripod_10_Entry'
GROUP BY who;
-- RESULT: Only ID_0 ever uses this device. Zero other cardholders, ever.

-- Check 4: timing — is this physically possible for a human?
SELECT Datetime
FROM badge_events
WHERE Device = 'JSR-LTG-D27-CR1-Tripod_10_Entry'
ORDER BY Datetime
LIMIT 10;
-- RESULT: Timestamps repeat within the same second, multiple times
-- per second, continuously across nearly 24 hours. Not physically
-- possible as human badge swipes.

-- VERDICT for ID 0: CONFIRMED SYSTEM NOISE.
-- One single malfunctioning device generating phantom "denied"
-- events. Not a real person, not a security risk.


-- ----------------------------------------------------------------
-- 1.3 — INVESTIGATION B: CardholderID '282' and other short IDs
-- ----------------------------------------------------------------
-- Check 1: denial reason for 282
SELECT DenialReason, COUNT(*) 
FROM badge_events 
WHERE CardholderID = '282' 
GROUP BY DenialReason;
-- RESULT: 100% "Invalid Facility Code" (5,827 events) — 
-- a DIFFERENT reason than ID 0's "Invalid Card Format"

-- Check 2: is 282 concentrated at one device like ID 0 was?
SELECT Zone, Device, COUNT(*) AS events
FROM badge_events
WHERE CardholderID = '282'
GROUP BY Zone, Device
ORDER BY events DESC;
-- RESULT: Spread across 7 zones, 12 devices. NOT concentrated
-- like ID 0. Mostly on 4-Wheeler vehicle gates specifically.

-- Check 3: timing test — is 282's pattern physically impossible,
-- like ID 0's was? (gap analysis using LAG)
WITH ordered_282 AS (
    SELECT 
        Datetime, Device,
        LAG(Datetime) OVER (ORDER BY Datetime) AS prev_datetime,
        LAG(Device) OVER (ORDER BY Datetime) AS prev_device
    FROM badge_events
    WHERE CardholderID = '282'
)
SELECT 
    COUNT(*) AS total_gaps,
    SUM(CASE WHEN (strftime('%s', Datetime) - strftime('%s', prev_datetime)) <= 2 
              AND Device != prev_device THEN 1 ELSE 0 END) AS impossible_jumps
FROM ordered_282
WHERE prev_datetime IS NOT NULL;
-- RESULT: total_gaps = 5826, impossible_jumps = 1152
-- NOTE: This initially looked like evidence of impossibility.
-- However see Check 5 below — this needs to be compared against
-- OTHER short IDs to know if 1152/5826 (19.8%) is actually
-- unusual, or a normal feature of this denial-reason population.

-- Check 4: find every other cardholder with a 0% grant rate and
-- 5+ denied attempts (excluding 0 and 282) to see if this is a
-- one-off or a pattern
SELECT 
    CardholderID,
    COUNT(*) AS total_events,
    SUM(CASE WHEN AccessResult='Denied' THEN 1 ELSE 0 END) AS denied,
    SUM(CASE WHEN AccessResult='Granted' THEN 1 ELSE 0 END) AS granted
FROM badge_events
WHERE CardholderID NOT IN ('0','282')
GROUP BY CardholderID
HAVING granted = 0 AND denied >= 5
ORDER BY denied DESC;
-- RESULT: 104 such cardholders found, mixing short IDs (under 1000)
-- and long IDs (real badge-number format). This split needed
-- further checking — see Check 5.

select count(DISTINCT CardholderID) as total
from badge_events
where CardholderID<=594 and CardholderID not in('0','594');

select CardholderID,
count(case when AccessResult='Denied' then 1 end) as total_denial,
count(*) as total,
round(count(case when AccessResult='Denied' then 1 end)*100.0/count(*),2) as total_denial_pct
from badge_events
group by CardholderID
having count(case when AccessResult='Denied' then 1 end)>=5 and round(count(case when AccessResult='Denied' then 1 end)*100.0/count(*),2)=100
order by total_denial_pct desc;

select distinct(DenialReason)
from badge_events;

select CardholderID,
count(case when AccessResult='Denied' then 1 end) as total_denial,
count(*) as total,
round(count(case when AccessResult='Denied' then 1 end)*100.0/count(*),2) as total_denial_pct
from badge_events
where CardholderID>594
group by CardholderID
having count(case when AccessResult='Denied' then 1 end)>=5 and round(count(case when AccessResult='Denied' then 1 end)*100.0/count(*),2)=100;


-- Check 5: find the natural break in the ID number range, instead
-- of guessing a cutoff
SELECT DISTINCT CAST(CardholderID AS INTEGER) AS id_num
FROM badge_events
WHERE CardholderID NOT IN ('0','282')
ORDER BY id_num
LIMIT 60;
-- RESULT: All short IDs cluster between 252 and 594. The next
-- distinct ID after 594 jumps straight to 6266 (a gap of 5,672,
-- nothing in between). This is a genuine structural break, not
-- an arbitrary cutoff. Boundary locked at <= 594.

-- Check 6: timing test applied to EVERY short ID individually
-- (not just 282) to see if impossible jumps are common or rare
-- across this group
WITH short_id_events AS (
    SELECT 
        CardholderID, Datetime, Device,
        LAG(Datetime) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS prev_datetime,
        LAG(Device) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS prev_device
    FROM badge_events
    WHERE CAST(CardholderID AS INTEGER) <= 594 
      AND CardholderID NOT IN ('594')
),
gaps AS (
    SELECT
        CardholderID, Datetime, Device, prev_datetime, prev_device,
        (strftime('%s', Datetime) - strftime('%s', prev_datetime)) AS gap_seconds,
        CASE WHEN Device = prev_device THEN 1 ELSE 0 END AS same_device
    FROM short_id_events
    WHERE prev_datetime IS NOT NULL
)
SELECT 
    CardholderID,
    COUNT(*) AS total_gaps,
    ROUND(AVG(gap_seconds), 1) AS avg_gap_sec,
    SUM(CASE WHEN gap_seconds <= 2 AND same_device = 0 THEN 1 ELSE 0 END) AS impossible_jumps
FROM gaps
GROUP BY CardholderID
ORDER BY total_gaps DESC
LIMIT 15;
-- RESULT (key comparison):
--   CardholderID 0   -> avg_gap 3.6 sec,    impossible_jumps = 72
--   CardholderID 282 -> avg_gap 14.5 sec,   impossible_jumps = 1152
--   CardholderID 270 -> avg_gap 655.8 sec,  impossible_jumps = 0
--   CardholderID 257 -> avg_gap 623.6 sec,  impossible_jumps = 0
--   CardholderID 274 -> avg_gap 984.8 sec,  impossible_jumps = 0
--   CardholderID 253 -> avg_gap 1279.5 sec, impossible_jumps = 0
--   (every other short ID also shows 0 impossible_jumps)
--
-- IMPORTANT: 282 is the ONLY short ID showing impossible jumps.
-- All 50 other short IDs show ZERO. This means 282 cannot simply
-- be lumped in with "the other short IDs are all fine" — it has
-- its own unusual signature. See Check 7 for the resolving test.

-- Check 7: denial reason comparison across all groups (the
-- decisive, resolving check)
SELECT DenialReason, COUNT(*) AS cnt
FROM badge_events
WHERE CAST(CardholderID AS INTEGER) <= 594 
  AND CardholderID NOT IN ('0','594')
GROUP BY DenialReason
ORDER BY cnt DESC;
-- RESULT: 100% "Invalid Facility Code" for ALL of 282 + the other
-- 50 short IDs combined (6,614 events). No exceptions.

SELECT DenialReason, COUNT(*) 
FROM badge_events 
WHERE CardholderID NOT IN ('0','282') 
  AND CAST(CardholderID AS INTEGER) >= 594
  AND AccessResult = 'Denied'
GROUP BY DenialReason 
ORDER BY COUNT(*) DESC;
-- RESULT: Real, normal cardholders (long IDs) are NEVER denied
-- for "Invalid Facility Code" — they get "Invalid Badge" (1,010)
-- or "Invalid Access Level" (125) instead.

-- VERDICT for 282 + other short IDs: GENUINE FINDING, NOT NOISE.
-- All 51 of these IDs (282 included) share one exact, consistent
-- denial reason that real cardholders never receive. This is a
-- real population of badges with an unrecognized facility code —
-- a fixable IT/access-configuration issue, not noise to discard.
-- (282's slightly different timing signature, Check 6, does not
-- override this — denial reason is the stronger, more specific
-- signal here, and it agrees across all 51 IDs without exception.)


-- ----------------------------------------------------------------
-- 1.4 — FINAL CLASSIFICATION (locking the result)
-- ----------------------------------------------------------------

DROP VIEW IF EXISTS genuine_events;

UPDATE badge_events
SET EventClass = CASE
    WHEN CardholderID = '0' 
        THEN 'SYSTEM_NOISE_DEVICE_FAULT'
    WHEN CardholderID = '282' 
         OR (CAST(CardholderID AS INTEGER) <= 594 AND CardholderID NOT IN ('594'))
        THEN 'GENUINE_FACILITY_CODE_MISMATCH'
    ELSE 'GENUINE_NORMAL'
END;

CREATE VIEW genuine_events AS 
SELECT * FROM badge_events WHERE EventClass != 'SYSTEM_NOISE_DEVICE_FAULT';


-- ----------------------------------------------------------------
-- 1.5 — VERIFY: final breakdown and funnel
-- ----------------------------------------------------------------

SELECT 
    EventClass, 
    COUNT(*) AS events, 
    COUNT(DISTINCT CardholderID) AS unique_ids,
    SUM(CASE WHEN AccessResult='Denied' THEN 1 ELSE 0 END) AS denied
FROM badge_events 
GROUP BY EventClass;
-- RESULT:
--   GENUINE_FACILITY_CODE_MISMATCH | 6614  | 52    | 6614
--   GENUINE_NORMAL                 | 58287 | 24235 | 1135
--   SYSTEM_NOISE_DEVICE_FAULT      | 23827 | 1     | 23827

SELECT 
    SUM(CASE WHEN AccessResult='Denied' THEN 1 ELSE 0 END) AS raw_denials,
    SUM(CASE WHEN AccessResult='Denied' AND EventClass != 'SYSTEM_NOISE_DEVICE_FAULT' 
             THEN 1 ELSE 0 END) AS genuine_denials,
    ROUND(
        SUM(CASE WHEN AccessResult='Denied' AND EventClass != 'SYSTEM_NOISE_DEVICE_FAULT' 
                 THEN 1.0 ELSE 0 END) / COUNT(*) * 100
    , 2) AS true_denial_rate_pct
FROM badge_events;
-- FINAL RESULT: raw_denials = 31576, genuine_denials = 7749,
-- true_denial_rate_pct = 8.73


select 
EventClass, 
shift,
    COUNT(*) AS events, 
    COUNT(DISTINCT CardholderID) AS unique_ids,
    SUM(CASE WHEN AccessResult='Denied' THEN 1 ELSE 0 END) AS denied
    from badge_events
    group by shift,EventClass;


    select CardholderID,
    count(case when AccessResult='Denied' then 1 end) as total_denials,
    count(*) as total_attempts,
    round(count(case when AccessResult='Denied' then 1 end)*100.0/count(*),2) as pct_denials
    from badge_events
    where EventClass='GENUINE_NORMAL' and DenialReason='Invalid Badge'
    group by CardholderID
    having count(case when AccessResult='Denied' then 1 end)>=5 and round(count(case when AccessResult='Denied' then 1 end)*100.0/count(*),2)=100
    order by pct_denials desc;
