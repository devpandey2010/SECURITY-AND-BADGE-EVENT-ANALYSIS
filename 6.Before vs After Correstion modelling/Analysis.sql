SELECT 
    'BEFORE (Raw, unfiltered)' AS scenario,
    COUNT(*) AS total_events,
    SUM(CASE WHEN AccessResult='Denied' THEN 1 ELSE 0 END) AS denials,
    ROUND(SUM(CASE WHEN AccessResult='Denied' THEN 1.0 ELSE 0 END)/COUNT(*)*100, 2) AS denial_rate_pct
FROM badge_events

UNION ALL

SELECT 
    'AFTER Fix 1 (remove device fault - ID 0)' AS scenario,
    COUNT(*) AS total_events,
    SUM(CASE WHEN AccessResult='Denied' AND CardholderID != '0' THEN 1 ELSE 0 END) AS denials,
    ROUND(SUM(CASE WHEN AccessResult='Denied' AND CardholderID != '0' THEN 1.0 ELSE 0 END)/COUNT(*)*100, 2) AS denial_rate_pct
FROM badge_events

UNION ALL

SELECT 
    'AFTER Fix 2 (also fix Facility Code Mismatch - 52 cards)' AS scenario,
    COUNT(*) AS total_events,
    SUM(CASE WHEN AccessResult='Denied' AND EventClass='GENUINE_NORMAL' THEN 1 ELSE 0 END) AS denials,
    ROUND(SUM(CASE WHEN AccessResult='Denied' AND EventClass='GENUINE_NORMAL' THEN 1.0 ELSE 0 END)/COUNT(*)*100, 2) AS denial_rate_pct
FROM badge_events;