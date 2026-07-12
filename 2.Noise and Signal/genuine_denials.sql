-- ============================================================
-- SECURITY BADGE EVENT ANALYSIS
-- INVALID BADGE — SECURITY RISK ANALYSIS (FINAL)
-- ============================================================
-- Goal: Among the 1,135 genuine normal denials, investigate the
-- "Invalid Badge" population specifically — these are cards that
-- are deactivated or unregistered in the system, yet someone is
-- still physically trying to use them to gain access. This is
-- the most security-relevant finding in the entire dataset.
-- ============================================================


-- ----------------------------------------------------------------
-- 1 — Scale: how big is the Invalid Badge problem overall?
-- ----------------------------------------------------------------

SELECT 
    DenialReason,
    COUNT(*) AS total_events,
    COUNT(DISTINCT CardholderID) AS unique_cards
FROM badge_events
WHERE EventClass = 'GENUINE_NORMAL' AND AccessResult = 'Denied'
GROUP BY DenialReason
ORDER BY total_events DESC;

-- RESULT:
--   Invalid Badge        | 1010 events | 201 unique cards
--   Invalid Access Level | 125 events  | 61 unique cards
-- Invalid Badge is the dominant denial reason in the genuine
-- normal population, affecting 201 distinct card IDs.


-- ----------------------------------------------------------------
-- 2 — Focus on cards with 5+ attempts (serious, repeated use
-- of an invalid/deactivated card — not a one-off mistake)
-- ----------------------------------------------------------------

SELECT 
    CardholderID,
    COUNT(*) AS total_attempts,
    COUNT(DISTINCT Zone) AS zones,
    COUNT(DISTINCT Device) AS devices,
    ROUND((strftime('%s', MAX(Datetime)) - strftime('%s', MIN(Datetime)))/60.0, 1) AS time_span_mins,
    MIN(Datetime) AS first_attempt,
    MAX(Datetime) AS last_attempt
FROM badge_events
WHERE EventClass = 'GENUINE_NORMAL'
  AND DenialReason = 'Invalid Badge'
GROUP BY CardholderID
HAVING total_attempts >= 5
ORDER BY total_attempts DESC;

-- RESULT: 84 cards with 5+ attempts
-- Attempts range from 5 (minimum threshold) to 38 (top offender)
-- Time spans range from 0.2 minutes to 951.8 minutes (nearly 16 hrs)


-- ----------------------------------------------------------------
-- 3 — Classify each card by behavioral risk pattern
-- (the key query for security prioritization)
-- ----------------------------------------------------------------

SELECT 
    CardholderID,
    COUNT(*) AS total_attempts,
    COUNT(DISTINCT Zone) AS zones,
    COUNT(DISTINCT Device) AS devices,
    ROUND((strftime('%s', MAX(Datetime)) - strftime('%s', MIN(Datetime)))/60.0, 1) AS time_span_mins,
    MIN(Datetime) AS first_attempt,
    MAX(Datetime) AS last_attempt,
    CASE 
        WHEN ROUND((strftime('%s', MAX(Datetime)) 
             - strftime('%s', MIN(Datetime)))/60.0, 1) <= 10 
            THEN 'BURST (<=10 min span)'
        WHEN COUNT(DISTINCT Zone) >= 2 
            THEN 'HIGH RISK (multi-zone, spread out)'
        ELSE 'MODERATE (single zone, spread out)'
    END AS risk_pattern
FROM badge_events
WHERE EventClass = 'GENUINE_NORMAL'
  AND DenialReason = 'Invalid Badge'
GROUP BY CardholderID
HAVING total_attempts >= 5
ORDER BY risk_pattern, total_attempts DESC;

-- RESULT: 3 distinct behavioral patterns:
--   BURST (<=10 min):           30 cards — likely frantic retry at
--                               one gate, less alarming
--   HIGH RISK (multi-zone):     11 cards — person moving around the
--                               facility trying multiple entry points
--                               with a deactivated card all day
--   MODERATE (single zone):     43 cards — repeated attempts in one
--                               zone across many hours, card still
--                               actively being used despite being invalid


-- ----------------------------------------------------------------
-- 13.4 — HIGH RISK cards only: the security watchlist
-- ----------------------------------------------------------------

SELECT 
    CardholderID,
    COUNT(*) AS total_attempts,
    COUNT(DISTINCT Zone) AS zones,
    COUNT(DISTINCT Device) AS devices,
    ROUND((strftime('%s', MAX(Datetime)) - strftime('%s', MIN(Datetime)))/60.0, 1) AS time_span_mins,
    MIN(Datetime) AS first_attempt,
    MAX(Datetime) AS last_attempt,
    GROUP_CONCAT(DISTINCT Zone) AS zones_attempted
FROM badge_events
WHERE EventClass = 'GENUINE_NORMAL'
  AND DenialReason = 'Invalid Badge'
GROUP BY CardholderID
HAVING COUNT(*) >= 5 AND COUNT(DISTINCT Zone) >= 2
ORDER BY total_attempts DESC;

-- RESULT: 11 cards on the security watchlist
-- Most critical: CardholderID 152660608
--   -> 12 attempts, 2 zones, 8 devices, over 15 hours (6:46AM-9:57PM)
--   -> Someone tried 8 different access points across 2 zones
--      with a deactivated card over an entire workday.


-- ----------------------------------------------------------------
-- 13.5 — Pattern summary (for the report table)
-- ----------------------------------------------------------------

WITH classified AS (
    SELECT 
        CardholderID,
        COUNT(*) AS attempts,
        COUNT(DISTINCT Zone) AS zones,
        ROUND((strftime('%s', MAX(Datetime)) 
               - strftime('%s', MIN(Datetime)))/60.0, 1) AS span_mins,
        CASE 
            WHEN ROUND((strftime('%s', MAX(Datetime)) 
                 - strftime('%s', MIN(Datetime)))/60.0, 1) <= 10 
                THEN 'BURST (<=10 min span)'
            WHEN COUNT(DISTINCT Zone) >= 2 
                THEN 'HIGH RISK (multi-zone, spread out)'
            ELSE 'MODERATE (single zone, spread out)'
        END AS risk_pattern
    FROM badge_events
    WHERE EventClass = 'GENUINE_NORMAL'
      AND DenialReason = 'Invalid Badge'
    GROUP BY CardholderID
    HAVING attempts >= 5
)
SELECT 
    risk_pattern,
    COUNT(*) AS card_count,
    SUM(attempts) AS total_attempts
FROM classified
GROUP BY risk_pattern
ORDER BY card_count DESC;

-- RESULT:
--   BURST (<=10 min span)           | 30 cards
--   HIGH RISK (multi-zone)          | 10 cards
--   MODERATE (single zone)          | 44 cards
--   TOTAL                           | 84 cards


-- ----------------------------------------------------------------
-- 13.6 — Zone distribution of Invalid Badge denials
-- (which zones are seeing the most invalid badge activity?)
-- ----------------------------------------------------------------

SELECT 
    Zone,
    COUNT(*) AS invalid_badge_events,
    COUNT(DISTINCT CardholderID) AS unique_cards
FROM badge_events
WHERE EventClass = 'GENUINE_NORMAL'
  AND DenialReason = 'Invalid Badge'
GROUP BY Zone
ORDER BY invalid_badge_events DESC;

-- RESULT: Shows which zones have the highest concentration of
-- deactivated card usage -- useful for security patrol prioritization


-- ----------------------------------------------------------------
-- 13.7 — Time of day: when are invalid badge attempts happening?
-- ----------------------------------------------------------------

SELECT 
    Hour,
    COUNT(*) AS invalid_badge_events,
    Shift
FROM badge_events
WHERE EventClass = 'GENUINE_NORMAL'
  AND DenialReason = 'Invalid Badge'
GROUP BY Hour, Shift
ORDER BY Hour;

-- RESULT: Shows which hours of day see most invalid badge use --
-- useful for understanding whether this is a shift-change issue
-- (people showing up with old/deactivated cards) or spread evenly