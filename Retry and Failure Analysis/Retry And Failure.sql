-- ============================================================
-- SECURITY BADGE EVENT ANALYSIS
-- SECTION 2: RETRY vs TRUE FAILURE ANALYSIS (FINAL)
-- ============================================================
-- Goal: Of the 7,749 genuine denials (from Section 1), check
-- whether some of these are just "quick retries" that resolved
-- into a successful entry shortly after — which would mean the
-- real number of PEOPLE actually blocked is smaller than 7,749.
-- ============================================================


-- ----------------------------------------------------------------
-- 2.1 — First attempt: check only the IMMEDIATE next event
-- (1-step lookahead), Granted within 120 sec = Recovered
-- ----------------------------------------------------------------

WITH ordered_events AS (
    SELECT 
        CardholderID, Datetime, AccessResult, Device, Zone, EventClass,
        LEAD(AccessResult) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next_result,
        LEAD(Datetime) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next_datetime
    FROM genuine_events
),
denials_only AS (
    SELECT 
        CardholderID, Datetime, Device, Zone, EventClass, next_result, next_datetime,
        (strftime('%s', next_datetime) - strftime('%s', Datetime)) AS gap_seconds,
        CASE
            WHEN next_result = 'Granted' 
                 AND (strftime('%s', next_datetime) - strftime('%s', Datetime)) <= 120
            THEN 'Recovered_Retry'
            ELSE 'True_Failure'
        END AS denial_outcome
    FROM ordered_events
    WHERE AccessResult = 'Denied'
)
SELECT 
    denial_outcome,
    COUNT(*) AS event_count,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM denials_only), 2) AS pct
FROM denials_only
GROUP BY denial_outcome;

-- RESULT: True_Failure = 7749 (100%), Recovered_Retry = 0 (0%)
-- Suspicious result -> investigated further below.


-- ----------------------------------------------------------------
-- 2.2 — Break down by EventClass to rule out "it's just the
-- facility-code group skewing this"
-- ----------------------------------------------------------------

WITH ordered_events AS (
    SELECT 
        CardholderID, Datetime, AccessResult, Device, Zone, EventClass,
        LEAD(AccessResult) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next_result,
        LEAD(Datetime) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next_datetime
    FROM genuine_events
),
denials_only AS (
    SELECT 
        CardholderID, EventClass, next_result, next_datetime, Datetime,
        CASE
            WHEN next_result = 'Granted' 
                 AND (strftime('%s', next_datetime) - strftime('%s', Datetime)) <= 120
            THEN 'Recovered_Retry'
            ELSE 'True_Failure'
        END AS denial_outcome
    FROM ordered_events
    WHERE AccessResult = 'Denied'
)
SELECT EventClass, denial_outcome, COUNT(*) AS cnt
FROM denials_only
GROUP BY EventClass, denial_outcome;

-- RESULT: GENUINE_FACILITY_CODE_MISMATCH -> 6614 True_Failure
--         GENUINE_NORMAL                -> 1135 True_Failure
-- Both groups show 100% True_Failure -- not just the facility-code
-- group. Confirms this isn't a one-group artifact.


-- ----------------------------------------------------------------
-- 2.3 — Manually inspect one real GENUINE_NORMAL cardholder who
-- has both a grant and several denials, to check the LOGIC itself
-- is working (not a query bug)
-- ----------------------------------------------------------------

SELECT CardholderID, COUNT(*) AS total, 
    SUM(CASE WHEN AccessResult='Denied' THEN 1 ELSE 0 END) AS denied,
    SUM(CASE WHEN AccessResult='Granted' THEN 1 ELSE 0 END) AS granted
FROM genuine_events
WHERE EventClass = 'GENUINE_NORMAL'
GROUP BY CardholderID
HAVING denied >= 1 AND granted >= 1
ORDER BY total DESC
LIMIT 5;

-- RESULT (top row): CardholderID 152524641, total=11, denied=10, granted=1

SELECT 
    CardholderID, Datetime, AccessResult, Device,
    LEAD(AccessResult) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next_result,
    LEAD(Datetime) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next_datetime
FROM genuine_events
WHERE CardholderID = '152524641'
ORDER BY Datetime;

-- RESULT: Granted once at 05:30:30, then 10 Denied events in a
-- row for the rest of the day, never granted again. Confirms the
-- query logic is correct -- "True_Failure" for all 10 is the
-- right answer for this real person.


-- ----------------------------------------------------------------
-- 2.4 — The decisive test: across ALL 7,749 genuine denials, how
-- many are EVER followed by a Granted event at all, with NO time
-- limit and NO same-device requirement (the widest possible check)
-- ----------------------------------------------------------------

WITH ordered_events AS (
    SELECT 
        CardholderID, Datetime, AccessResult, Device, EventClass,
        LEAD(AccessResult) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next_result,
        LEAD(Datetime) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next_datetime
    FROM genuine_events
)
SELECT COUNT(*) AS denied_followed_by_granted_any_gap
FROM ordered_events
WHERE AccessResult = 'Denied' AND next_result = 'Granted';

-- RESULT: 14
-- Only 14 out of 7,749 genuine denials are EVER followed by a
-- grant at all, even with zero restrictions. This is the proof
-- that the 100% True_Failure result is a real finding, not a bug.


-- ----------------------------------------------------------------
-- 2.5 — Inspect those 14 cases directly to see how far apart they
-- actually are
-- ----------------------------------------------------------------

WITH ordered_events AS (
    SELECT 
        CardholderID, Datetime, AccessResult, Device, EventClass,
        LEAD(AccessResult) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next_result,
        LEAD(Datetime) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next_datetime,
        LEAD(Device) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next_device
    FROM genuine_events
)
SELECT 
    CardholderID, Datetime, Device, next_datetime, next_device,
    (strftime('%s', next_datetime) - strftime('%s', Datetime)) AS gap_seconds
FROM ordered_events
WHERE AccessResult = 'Denied' AND next_result = 'Granted';

-- RESULT: 14 rows. Gaps range from 232 seconds to 56,734 seconds
-- (nearly 16 hours). None look like genuine quick retries -- they
-- look like unrelated events later in the person's day (e.g.
-- denied at entry in the morning, granted at exit that evening).


-- ----------------------------------------------------------------
-- 2.6 — FINAL CHECK: widen the lookahead to the next 5 events
-- (not just 1), requiring SAME DEVICE and within 3 minutes (180
-- sec), to rule out "maybe recovery happens 2-5 steps later, just
-- not on the very next event"
-- ----------------------------------------------------------------

WITH ordered_events AS (
    SELECT 
        CardholderID, Datetime, AccessResult, Device, EventClass,
        LEAD(AccessResult, 1) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next1_result,
        LEAD(Datetime, 1)     OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next1_time,
        LEAD(Device, 1)       OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next1_device,
        LEAD(AccessResult, 2) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next2_result,
        LEAD(Datetime, 2)     OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next2_time,
        LEAD(Device, 2)       OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next2_device,
        LEAD(AccessResult, 3) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next3_result,
        LEAD(Datetime, 3)     OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next3_time,
        LEAD(Device, 3)       OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next3_device,
        LEAD(AccessResult, 4) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next4_result,
        LEAD(Datetime, 4)     OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next4_time,
        LEAD(Device, 4)       OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next4_device,
        LEAD(AccessResult, 5) OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next5_result,
        LEAD(Datetime, 5)     OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next5_time,
        LEAD(Device, 5)       OVER (PARTITION BY CardholderID ORDER BY Datetime) AS next5_device
    FROM genuine_events
),
denials_only AS (
    SELECT 
        CardholderID, Datetime, Device, EventClass,
        CASE
            WHEN next1_result = 'Granted' AND next1_device = Device 
                 AND (strftime('%s', next1_time) - strftime('%s', Datetime)) <= 180 THEN 1
            WHEN next2_result = 'Granted' AND next2_device = Device 
                 AND (strftime('%s', next2_time) - strftime('%s', Datetime)) <= 180 THEN 2
            WHEN next3_result = 'Granted' AND next3_device = Device 
                 AND (strftime('%s', next3_time) - strftime('%s', Datetime)) <= 180 THEN 3
            WHEN next4_result = 'Granted' AND next4_device = Device 
                 AND (strftime('%s', next4_time) - strftime('%s', Datetime)) <= 180 THEN 4
            WHEN next5_result = 'Granted' AND next5_device = Device 
                 AND (strftime('%s', next5_time) - strftime('%s', Datetime)) <= 180 THEN 5
            ELSE 0
        END AS recovered_after_n_attempts
    FROM ordered_events
    WHERE AccessResult = 'Denied'
)
SELECT 
    CASE WHEN recovered_after_n_attempts = 0 THEN 'True_Failure' ELSE 'Recovered_Retry' END AS outcome,
    COUNT(*) AS event_count,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM denials_only), 2) AS pct
FROM denials_only
GROUP BY outcome;

-- RESULT: True_Failure = 7749 (100.0%), Recovered_Retry = 0 (0%)
-- Even with a 5-event lookahead window, same-device requirement,
-- and a realistic 3-minute cutoff, the result is unchanged. This
-- confirms (not just suggests) that quick same-device retries
-- essentially do not exist in this dataset for genuine denials.


-- ----------------------------------------------------------------
-- 2.7 — FINAL NUMBER carried forward to Section 3
-- ----------------------------------------------------------------
-- No retry-based deduction is needed. All 7,749 genuine denials
-- can be treated as standalone, non-duplicated events for the
-- time/cost impact model in Section 3.

SELECT COUNT(*) AS genuine_denials_for_section3
FROM genuine_events
WHERE AccessResult = 'Denied';

-- RESULT: 7749