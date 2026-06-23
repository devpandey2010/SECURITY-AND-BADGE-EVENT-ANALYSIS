--==============================================================
-- Goal: The original report suggested "mass badge renewal" with
-- no number behind it. This quantifies exactly how many cards
-- need replacement, what it costs, and whether it's really
-- necessary -- using the Facility Code Mismatch group from
-- Section 1 (52 distinct CardholderIDs, including 282).
--===============================================================
-- Query 1: How many cards, and total cost at Rs.100/card
--The Cost at Rs 100/card has Been suggested by the Mentor 

SELECT 
    COUNT(DISTINCT CardholderID) AS cards_needing_replacement,
    COUNT(DISTINCT CardholderID) * 100 AS cost_inr_at_100_per_card
FROM genuine_events
WHERE EventClass = 'GENUINE_FACILITY_CODE_MISMATCH';

-- RESULT: 52 cards, Rs.5,200 total cost

-- Query 2: Is replacement equally urgent for all 52, or concentrated 
-- in a few actively-used cards?
SELECT 
    CASE WHEN attempts >= 10 THEN 'High priority (10+ attempts)'
         WHEN attempts >= 3 THEN 'Medium priority (3-9 attempts)'
         ELSE 'Low priority (1-2 attempts)' END AS priority,
    COUNT(*) AS card_count,
    SUM(attempts) AS total_attempts
FROM (
    SELECT CardholderID, COUNT(*) as attempts
    FROM genuine_events
    WHERE EventClass = 'GENUINE_FACILITY_CODE_MISMATCH'
    GROUP BY CardholderID
)
GROUP BY priority;

-- RESULT:
--   High priority (10+ attempts)   | 26 cards | 6,515 attempts (98.5%)
--   Medium priority (3-9 attempts) | 15 cards | 86 attempts (1.3%)
--   Low priority (1-2 attempts)    | 11 cards | 13 attempts (0.2%)
-- 26 of 52 cards (50%) explain 98.5% of the total denial volume in
-- this group. Replacement is genuinely necessary, but urgency is
-- heavily concentrated -- not equally spread across all 52 cards.