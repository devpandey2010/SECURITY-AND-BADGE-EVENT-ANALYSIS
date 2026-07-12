-- ============================================================
-- BADGE ACCESS EVENTS ANALYSIS — 1 MAY 2026
-- Dataset: 88,728 events | 21 zones | 193 devices | 24,288 cardholders
-- ============================================================
-- TABLE: badge_events
-- Columns: Datetime, Date, Time, Hour, TimeSlot30, Shift,
--          IsAfterHours, Zone, Door, Reader, DeviceDesc, Device,
--          AccessPointType, Direction, Event, AccessResult,
--          DenialReason, CardholderID
-- ============================================================

-- ============================================================
-- SECTION 1: OVERVIEW & KPIs
-- ============================================================

-- 1.1 Overall event summary (KPI card values)

select count(*) as total_events,
count(case when AccessResult="Granted" then 1 end) as total_granted_session,
count(case when AccessResult="Denied" then 1 end) as total_denied_session,
round(count(case when AccessResult="Denied" then 1 end)*100.0/count(*),2) as Access_denial_rate,
count(distinct cardholderid) as total_card_holder,
  COUNT(DISTINCT Device) as total_device,
  count(distinct Zone)   as total_zone                                        
FROM badge_events;

-- 1.2 Event type breakdown (all 6 event types with share %)
select event,
count(*) as total_count_per_event,
round(count(*)*100.0/(select count(*) from badge_events),2) as pct_of_event
from badge_events
group by event
order by total_count_per_event desc;

select DenialReason,
count(case when AccessResult='Denied' then  1 end) as total_denial,
round(count(case when AccessResult='Denied' then 1 end)*100.0/(select count(*) from badge_events where AccessResult='Denied'),2) as pct
from badge_events
group by DenialReason;

---- ============================================================
-- SECTION 2: ZONE ANALYSIS
-- ============================================================

-- 2.1 Zone-level access summary — volume + denial rate
select zone,
count(*) as total_event,
count(case when AccessResult="Granted" then 1 end) as total_granted,
count(case when AccessResult="Denied" then 1 end) as total_denied_session,
round(count(case when AccessResult="Denied" then 1 end)*100.0/count(*),2) as denial_rate
from badge_events
group by zone
order by denial_rate desc;


-- 2.2 Dead zones — 0 successful grants (hardware issue / decommissioned)
SELECT 
    Zone,
    COUNT(*) AS total_attempts
FROM badge_events
GROUP BY Zone
HAVING SUM(CASE WHEN AccessResult = 'Granted' THEN 1 ELSE 0 END) = 0
ORDER BY total_attempts DESC;

-- 2.3 Zone traffic share (% of total events per zone)
select zone,
count(*) as total_event_per_zone,
round(count(*)*100.0/(select count(*) from badge_events),2) as pct_traffic
from badge_events
group by Zone
order by  total_event_per_zone desc;

-- ============================================================
-- SECTION 3: TIME & SHIFT ANALYSIS
-- ============================================================

-- 3.1 Hourly traffic — granted vs denied per hour
select
Hour,
count(*) as total_events,
count(case when AccessResult="Granted" then 1 end) as total_granted,
count(case when AccessResult="Denied" then 1 end) as total_denied_session,
round(count(case when AccessResult="Denied" then 1 end)*100.0/count(*),2) as denial_rate
from badge_events
group by Hour
order by denial_rate desc;

-- 3.2 Shift-wise breakdown — Morning / Afternoon / Night

select shift,
count(*) as total_events,
count(case when AccessResult="Granted" then 1 end) as total_granted,
count(case when AccessResult="Denied" then 1 end) as total_denied_session,
round(count(case when AccessResult="Denied" then 1 end)*100.0/count(*),2) as denial_rate
from badge_events
group by Shift
order by total_events desc;


--3.3 Top 10 busiest 30-minute time slots
SELECT 
    TimeSlot30,
    COUNT(*)  AS events
FROM badge_events
GROUP BY TimeSlot30
ORDER BY events DESC
LIMIT 10;

-- 3.4 Zone traffic by shift (heatmap source)
select 
ZONE,
shift, count(*) as total_event_per_zone_per_shift
from badge_events
group by zone,shift
order by zone, total_event_per_zone_per_shift desc;

-- ============================================================
-- SECTION 4: DENIAL ROOT CAUSE ANALYSIS
-- ============================================================

-- 4.1 Denial reason breakdown — share of all denials

select DenialReason,
count(*) as count,
round(count(*)*100.0/(select count(*) from badge_events where accessresult='Denied'),2) as pct_of_denials
from badge_events
where AccessResult='Denied'
group by DenialReason
order by count desc;

-- 4.2 Denial reason by zone — to isolate systemic issues
select zone,
DenialReason,
count(*) as count 
from badge_events
where AccessResult="Denied"
group by zone,DenialReason
order by zone,count desc;

-- 4.3 Top 10 devices with most denials
SELECT 
    Device,
    Zone,
    AccessPointType,
    Direction,
    Denialreason,
    COUNT(*) AS total_denials,
    COUNT(DISTINCT CardholderID)  AS unique_denied_cards
FROM badge_events
WHERE AccessResult = 'Denied'
GROUP BY Device,DenialReason
ORDER BY total_denials DESC
LIMIT 10;

-- 4.4 Invalid Card Format — concentrated in which zones?
select 
zone,count(*) as invalid_format_count
from badge_events
where event="Invalid Card Format"
group by Zone
order by invalid_format_count desc;

-- 4.5 Invalid Facility Code — concentrated in which zones?
SELECT 
    Zone,
    COUNT(*)                                                                      AS invalid_facility_code_count
FROM badge_events
WHERE Event = 'Invalid Facility Code'
GROUP BY Zone
ORDER BY invalid_facility_code_count DESC;


select CardholderID,
DenialReason,
zone,
count(case when AccessResult='Denied' then 1 end) as total_denials
from badge_events
group by CardholderID,DenialReason,zone;


-- ============================================================
-- SECTION 5: ACCESS POINT ANALYSIS
-- ============================================================
-- 5.1 Access point type performance — 4-Wheeler vs Turnstile vs 2-Wheeler
SELECT 
    AccessPointType,
    COUNT(*)  AS total_events,
    count(CASE WHEN AccessResult = 'Granted' THEN 1 end)AS granted,
    count(CASE WHEN AccessResult = 'Denied'  THEN 1 End) AS denied,
    ROUND(count(CASE WHEN AccessResult = 'Denied' THEN 1.0 END)*100.0
          / COUNT(*),1)  AS denial_rate_pct
FROM badge_events
GROUP BY AccessPointType
ORDER BY total_events DESC;

--5.2 Entry vs Exit denial rate comparison
select Direction,
count(*) as total_event,
count(case when AccessResult="Denied" then 1 end) as total_denial,
ROUND(count(CASE WHEN AccessResult = 'Denied' THEN 1 END)*100.0/count(*),2)  AS denial_rate_pct
from badge_events
group by Direction
order by total_denial desc;

-- 5.3 Top 10 busiest devices — volume + denial rate
SELECT 
    Device,
    Zone,
    Direction,
    AccessPointType,
    COUNT(*) AS total_events,
    ROUND(SUM(CASE WHEN AccessResult = 'Denied' THEN 1.0 ELSE 0 END)
          / COUNT(*) * 100, 1) AS denial_rate_pct
FROM badge_events
GROUP BY Device
ORDER BY total_events DESC
LIMIT 10;

-- 5.4 Devices with 100% denial rate (min 5 attempts — likely faulty readers)
SELECT 
    Device,
    Zone,
    AccessPointType,
    COUNT(*) AS total_attempts
FROM badge_events
GROUP BY Device
HAVING Count(CASE WHEN AccessResult = 'Granted' THEN 1 END) = 0
   AND COUNT(*) >= 5
ORDER BY total_attempts DESC;

-- ============================================================
-- SECTION 6: CARDHOLDER BEHAVIOUR ANALYSIS
-- ============================================================

-- 6.1 Top 20 most active cardholders (excluding anomalous IDs 0 and 282)

Select CardholderID,
count(*) as total_no_of_visit,
count(case when AccessResult="Granted" then 1 end)  as number_of_time_granted,
count(case when AccessResult="Denied" then 1 end) as number_of_time_denied,
round(count(case when AccessResult="Denied" then 1 end)*100.0/count(*),2) as denial_rate_per_cardholder,
count(distinct zone) as diff_zone_visited
from badge_events
group by CardholderID
order by denial_rate_per_cardholder desc;

-- 6.2 Repeat denial offenders — denied 10+ times
select CardholderID,
count(case when AccessResult="Denied" then 1 end) as total_denials,
count(distinct zone) as zone_denial_at,
group_concat(distinct DenialReason) as reasons
from badge_events
where CardholderID not in('0','282')
group by CardholderID
having total_denials>=10
order by total_denials DESC
limit 20;


-- 6.3 Ghost cards — never granted, always denied (min 3 attempts)
SELECT 
    CardholderID,
    COUNT(*)                                                                      AS total_attempts,
    COUNT(DISTINCT Device)                                                        AS devices_attempted,
    COUNT(DISTINCT Zone)                                                          AS zones_attempted,
    GROUP_CONCAT(DISTINCT DenialReason)                                           AS denial_reasons
FROM badge_events
GROUP BY CardholderID
HAVING SUM(CASE WHEN AccessResult = 'Granted' THEN 1 ELSE 0 END) = 0
   AND COUNT(*) >= 5
ORDER BY total_attempts DESC;

---How many devices are present in eacch zone

select zone,count(distinct device) as number_of_devices
from badge_events
group by zone;

select CardholderID,
device,
count(case when AccessResult='Denied' then 1 end) as total_denials
from badge_events
where CardholderID='0' and DenialReason='Invalid Badge'
group by CardholderID,device;


--only for LTG but it only cover 40% we have to go more deeper
select CardholderID,
device,
count(case when AccessResult='Denied' then 1 end) as total_denials
from badge_events
where CardholderID='282' and zone='LTG'and DenialReason='Invalid Facility Code'
group by CardholderID,device;

select cardholderid,
count(case when AccessResult='Denied' then 1 end) as total_denials
from badge_events
where DenialReason='Invalid Facility Code'
group by CardholderID;


-- ============================================================
-- SECTION 7: SECURITY FLAGS
-- ============================================================

-- 7.1 High denial rate cardholders (min 5 attempts, >80% denied)
--     These cards should be investigated or deactivated
select CardholderID,
count(*) as total_attempts,
count(case when AccessResult="Denied" then 1 end) as total_denial,
round(count(case when AccessResult="Denied" then 1 end)*100.0/count(*),2) as denial_rate
from badge_events
WHERE CardholderID NOT IN ('0', '282')
group by CardholderID
having count(*)>5 and round(count(case when AccessResult="Denied" then 1 end)*100.0/count(*),2) >80
order by total_attempts desc;

-- 7.2 Devices flagged — high volume + high denial (>40% denial, >500 events)
--     These readers likely need maintenance or reconfiguration
SELECT 
    Device,
    Zone,
    AccessPointType,
    Direction,
    COUNT(*)                                                                      AS total_events,
    SUM(CASE WHEN AccessResult = 'Denied' THEN 1 ELSE 0 END)                     AS denials,
    ROUND(SUM(CASE WHEN AccessResult = 'Denied' THEN 1.0 ELSE 0 END)
          / COUNT(*) * 100, 1)                                                    AS denial_rate_pct
FROM badge_events
GROUP BY Device
HAVING total_events >= 500 AND denial_rate_pct > 40
ORDER BY denials DESC;

-- ============================================================
-- SECTION 8: WINDOW FUNCTIONS & ADVANCED QUERIES
-- ============================================================

-- 8.1 Running total of denied events by hour (cumulative denial load)
select hour,
count(*) as hourly_denials,
sum(count(*))over(order by hour rows between UNBOUNDED PRECEDING and CURRENT row) as running_denials
from badge_events
where AccessResult="Denied"
group by hour;

-- 8.2 Zone denial rank (RANK by denial rate among zones with >100 events)

select zone,
total_events,
denial_rate,
Rank()over(partition by zone order by denial_rate desc)  
from(  
select zone,
count(*) as total_events,
count(case when AccessResult="Denied" then 1 end) as total_denials,
round(count(case when AccessResult="Denied" then 1 end)*100.0/count(*),2) as denial_rate
from badge_events
group by zone
having total_events>100) sub;

-- 8.3 Cardholder first entry and last exit (working hours reconstruction)

SELECT
CardholderID,
Min(Datetime) as first_event,
Max(datetime) as last_event,
count(*) as total_swipes,
count(distinct zone)  as zone_accessed
FROM badge_events
WHERE AccessResult = 'Granted'
  AND CardholderID NOT IN ('0', '282')
GROUP BY CardholderID
ORDER BY total_swipes DESC
LIMIT 20;

-- 8.4 Peak denial hour per zone (which hour has most denials in each zone)
SELECT Zone, Hour, hourly_denials
FROM (
    SELECT 
        Zone,
        Hour,
        COUNT(*) AS hourly_denials,
        RANK() OVER (PARTITION BY Zone ORDER BY count(*) desc)AS rnk
    FROM badge_events
    WHERE AccessResult = 'Denied'
    GROUP BY Zone, Hour
) ranked
WHERE rnk = 1
ORDER BY hourly_denials DESC;


select 



 











