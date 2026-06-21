
select * from genuine_events;

select Hour,count(*) as genuine_denial_counts
from genuine_events
where Accessresult="Denied"
group by hour
order by genuine_denial_counts desc;

SELECT 
    CASE
        WHEN Hour >= 6 AND Hour < 14 THEN 'Shift A (6AM-2PM)'
        WHEN Hour >= 14 AND Hour < 22 THEN 'Shift B (2PM-10PM)'
        ELSE 'Shift C (10PM-6AM)'
    END AS ShiftABC,
    CASE
        WHEN (Hour >= 9 AND Hour < 17) OR (Hour = 17) THEN 'Gen Shift (9AM-5PM)'
        ELSE 'Not Gen Shift'
    END AS GenShiftFlag,
    COUNT(*) AS genuine_denial_count
FROM genuine_events
WHERE AccessResult = 'Denied'
GROUP BY ShiftABC, GenShiftFlag
ORDER BY ShiftABC, GenShiftFlag;

SELECT 
    CASE
        WHEN Hour >= 9 AND Hour <= 17 THEN 'Gen Shift (9AM-5:30PM)'
        ELSE 'Not Gen Shift'
    END AS GenShiftFlag,
    COUNT(*) AS genuine_denial_count
FROM genuine_events
WHERE AccessResult = 'Denied'
GROUP BY GenShiftFlag;

SELECT 
    zone,
    DenialReason,
    COUNT(*) AS denial_count
FROM genuine_events
WHERE AccessResult = 'Denied'
  AND Hour IN (5, 6)
GROUP BY  zone,DenialReason
ORDER BY denial_count DESC
LIMIT 15;


SELECT 
    CASE
        WHEN Hour >= 6 AND Hour < 14 THEN 'Shift A (6AM-2PM)'
        WHEN Hour >= 14 AND Hour < 22 THEN 'Shift B (2PM-10PM)'
        ELSE 'Shift C (10PM-6AM)'
    END AS ShiftABC,
    COUNT(*) AS denial_count,
    COUNT(*) * 5  AS seconds_lost_at_5sec,
    COUNT(*) * 10 AS seconds_lost_at_10sec,
    COUNT(*) * 15 AS seconds_lost_at_15sec,
     ROUND(COUNT(*) * 5 /3600.0, 1) AS hours_lost_at_5sec,
    ROUND(COUNT(*) * 10 /3600.0, 1) AS hours_lost_at_10sec,
     ROUND(COUNT(*) * 15 /3600.0, 1) AS hours_lost_at_15sec
FROM genuine_events
WHERE AccessResult = 'Denied'
GROUP BY ShiftABC
ORDER BY ShiftABC;

SELECT 
    ShiftLabel,
    denial_count,
    ROUND(denial_count * 5  / 3600.0, 2) AS hours_at_5sec,
    ROUND(denial_count * 5  / 3600.0 * 150, 0) AS cost_inr_at_5sec,
    ROUND(denial_count * 10 / 3600.0, 2) AS hours_at_10sec,
    ROUND(denial_count * 10 / 3600.0 * 150, 0) AS cost_inr_at_10sec,
    ROUND(denial_count * 15 / 3600.0, 2) AS hours_at_15sec,
    ROUND(denial_count * 15 / 3600.0 * 150, 0) AS cost_inr_at_15sec
FROM (
    SELECT 
        CASE
            WHEN Hour >= 6 AND Hour < 14 THEN 'Shift A (6AM-2PM)'
            WHEN Hour >= 14 AND Hour < 22 THEN 'Shift B (2PM-10PM)'
            ELSE 'Shift C (10PM-6AM)'
        END AS ShiftLabel,
        COUNT(*) AS denial_count
    FROM genuine_events
    WHERE AccessResult = 'Denied'
    GROUP BY ShiftLabel

    UNION ALL

    SELECT 'Gen Shift (9AM-5:30PM)' AS ShiftLabel, COUNT(*) AS denial_count
    FROM genuine_events
    WHERE AccessResult = 'Denied' AND Hour >= 9 AND Hour <= 17

    UNION ALL

    SELECT 'TOTAL (Full Day)' AS ShiftLabel, COUNT(*) AS denial_count
    FROM genuine_events
    WHERE AccessResult = 'Denied'
)
ORDER BY 
    CASE ShiftLabel
        WHEN 'Shift A (6AM-2PM)' THEN 1
        WHEN 'Shift B (2PM-10PM)' THEN 2
        WHEN 'Shift C (10PM-6AM)' THEN 3
        WHEN 'Gen Shift (9AM-5:30PM)' THEN 4
        WHEN 'TOTAL (Full Day)' THEN 5
    END;





