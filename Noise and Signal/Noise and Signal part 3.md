# Security Badge Event Analysis
# Deep-Dive Investigation — CardholderID 282

> ** CORRECTION NOTICE (read this first):**
> This file's *evidence* (the multi-zone, rapid cross-device gap
> analysis below) is still accurate and was reused later. However,
> its final conclusion — that ID 282 is "system noise" to be
> excluded from genuine analysis — has been **corrected** in
> `deepdive_facilitycode_population.md`.
>
> That later investigation found ID 282 shares its exact denial
> reason ("Invalid Facility Code," 100% of the time) with ~50 other
> short-numbered cardholder IDs, none of which show the
> physically-impossible timing signature that ID 0 (the genuinely
> noisy one) shows. The corrected conclusion is: **ID 282 is NOT
> noise — it is part of a real, distinct finding: a population of
> badges rejected for an unrecognized facility code.**
>
> See `deepdive_facilitycode_population.md` for the corrected
> conclusion and the queries that prove it. This file is kept as-is
> below for the historical record and because the gap-analysis
> technique in it is still useful and correct.

---


## Why this file exists separately from the Device 27 deep-dive

CardholderID `0` and `282` were both originally grouped together as
"ghost IDs" / system noise in Section 1. But they turned out to have
genuinely different patterns once examined closely, so they deserve
separate investigations rather than one shared explanation.

The `JSR-LTG-D27-CR1` deep-dive showed ID `0` is almost certainly a
**single malfunctioning sensor/reader** logging phantom events.

This file investigates ID `282` on its own and arrives at a
**different** conclusion — not a single broken device, but something
closer to a **systemic fault specific to 4-Wheeler vehicle gates
across multiple zones**.

---

## Step 1 — Starting observation: which devices does ID 282 hit?

```sql
SELECT Zone, Device, COUNT(*) AS events
FROM badge_events
WHERE CardholderID = '282'
GROUP BY Zone, Device
ORDER BY events DESC;
```

**Result:**

| Zone | Device | Events |
|---|---|---|
| LTG | JSR-LTG-D17-CR2-4_Wheeler_Exit | 1,587 |
| TEG | JSR-TEG-D4-CR2-4_Wheeler_Entry | 871 |
| LTG | JSR-LTG-D18-CR1-4_Wheeler_Entry | 745 |
| TEG | JSR-TEG-D7-CR2-4_Wheeler_Exit | 731 |
| BMG | JSR-BMG-D4-CR2-4_Wheeler_Exit | 495 |
| BMG | JSR-BMG-D6-CR1-4_Wheeler_Entry | 366 |
| PHG | JSR-PHG-D9-CR1-4_Wheeler_Entry | 347 |
| ORG | JSR-ORG-D4-LCR2-4_Wheeler_Exit | 323 |
| PHG | JSR-PHG-D10-CR2-4_Wheeler_Exit | 202 |
| ORG | JSR-ORG-D3-LCR1-4_Wheeler_Entry | 106 |
| HSM | JSR-HSM-D3-CR2-EXIT | 52 |
| LDC | JSR-LDC-D4-LR2-Four_Whler_Exit | 2 |
| **Total** | | **5,827** |

Unlike ID `0` (98.9% concentrated at one single device), ID `282` is
spread across **7 zones and 12 different devices**, with no single
device dominating.

---

## Step 2 — Confirming the 4-Wheeler concentration

```sql
SELECT COUNT(*) AS total_4wheeler_denials
FROM badge_events
WHERE CardholderID = '282'
  AND DeviceDesc IN ('4_Wheeler_Exit', '4_Wheeler_Entry', 'Four_Whler_Exit');
```

**Result:** 5,775 out of 5,827 total events = **99.10%**

> **Note on a query bug caught during this analysis:** An earlier
> version of this query used `DeviceDesc = '4_Wheeler_Exit' OR
> DeviceDesc = '4_Wheeler_Entry'` and returned 5,773 — undercounting
> by 2 rows. The cause was a **typo in the raw data**: one zone
> (LDC) logs its device description as `Four_Whler_Exit` (missing
> the "ee" in Wheeler) instead of `4_Wheeler_Exit`. Exact-match
> string comparisons silently miss spelling inconsistencies like
> this. The corrected query uses `IN (...)` with all known spelling
> variants. **Lesson: always check `SELECT DISTINCT` on a text
> column before filtering on it with exact-match conditions.**

The remaining 52 events (0.9%) are at `JSR-HSM-D3-CR2-EXIT`, which is
a different door type, not a vehicle gate — small enough to treat as
a minor exception rather than changing the overall conclusion.

**Conclusion so far:** ID `282` is overwhelmingly tied to **4-Wheeler
vehicle gates specifically** — not pedestrian turnstiles, not
2-wheeler gates — across multiple zones.

---

## Step 3 — Testing two competing theories

Given the multi-zone, multi-device spread (unlike ID 0's single-device
concentration), two theories were considered:

- **Theory A:** ID `282` represents one specific vehicle/card that
  is invalid, and that vehicle happens to drive through many
  different zones during the day
- **Theory B:** ID `282` is a generic fallback code that gets logged
  whenever *any* 4-Wheeler reader, at any zone, fails to read a
  vehicle tag — meaning many different real vehicles could be
  behind these events, not one repeat offender

**The test:** if Theory A is true (one vehicle), gaps between
consecutive `282` events should look like realistic vehicle travel
time between zones (multiple minutes, since the zones are
physically distant). If Theory B is true (a generic fault code),
gaps should look fast and clustered, often switching between
different, physically distant devices in a way no single vehicle
could achieve.

---

## Step 4 — Hourly distribution

```sql
SELECT Hour, COUNT(*) AS events
FROM badge_events
WHERE CardholderID = '282'
GROUP BY Hour
ORDER BY Hour;
```

**Result (selected hours):**

| Hour | Events | Hour | Events |
|---|---|---|---|
| 0 | 15 | 14 | 805 |
| 5 | 339 | 17 | 585 |
| 6 | 556 | 21 | 433 |
| 13 | 477 | 22 | 506 |

Activity is present in every hour of the day, with noticeable spikes
around shift-change windows (5–6 AM, 1–2 PM, 5 PM, 9–10 PM) — this
roughly tracks with when vehicle traffic (trucks, staff cars) would
naturally be highest, which is at least consistent with real vehicle
movement, unlike ID 0's pattern which showed no relation to shift
timing at all.

---

## Step 5 — Gap analysis between consecutive events (the decisive test)

This required computing the time difference between every
consecutive pair of `282` events, in order:

```sql
SELECT 
    Datetime,
    Zone,
    Device,
    LAG(Datetime) OVER (ORDER BY Datetime) AS prev_time,
    (strftime('%s', Datetime) 
     - strftime('%s', LAG(Datetime) OVER (ORDER BY Datetime))) AS gap_seconds
FROM badge_events
WHERE CardholderID = '282'
ORDER BY Datetime;
```

**Result — distribution of gaps between consecutive events:**

| Gap Range | Count | % of all gaps |
|---|---|---|
| 0–5 sec (immediate retry) | 4,122 | **70.8%** |
| 6–15 sec | 834 | 14.3% |
| 16–60 sec | 591 | 10.1% |
| 1–5 min | 249 | 4.3% |
| 5–30 min | 29 | 0.5% |
| 30+ min | 1 | 0.04% |

**This result rules out Theory A.** If this were one specific
vehicle driving between LTG, TEG, BMG, PHG, ORG (zones that are
physically distant from each other within a steel plant), gaps of
just a few seconds between attempts at different zones would be
physically impossible — no vehicle can be at two distant gates 5
seconds apart.

**Follow-up check — for the fast (≤5 sec) gaps specifically, is the
device the same or different each time?**

```sql
-- Computed via Python pandas using LAG-equivalent logic on Device
-- (logic: for each pair of consecutive events with gap <= 5 sec,
-- compare the Device of the current row to the Device of the
-- previous row)
```

**Result:**

| Quick retry (≤5 sec) pattern | Count |
|---|---|
| Same device both times | 2,505 |
| **Different device** | **1,617** |

**1,617 times**, a `282` event was logged at one device, and within
5 seconds, another `282` event was logged at a **completely
different device** — in several cases, a different zone entirely.
This is not physically possible for a single vehicle or a single
card. It strongly supports **Theory B**: `282` behaves like a
generic fallback/default value that multiple different reader units
can independently log at nearly the same time, rather than one
tracked object moving through the building.

---

## Step 6 — Final conclusion for ID 282

| Claim | Confidence | Why |
|---|---|---|
| 99.1% of ID 282's denials occur at 4-Wheeler vehicle gates specifically | **Proven by data** | Direct count, cross-checked against DeviceDesc spelling variants |
| ID 282 is NOT one single tracked vehicle/card | **Strongly supported** | 1,617 instances of events at different, physically distant devices within 5 seconds of each other — impossible for one vehicle |
| ID 282 is most likely a generic/default fallback ID specific to 4-Wheeler tag read failures | **Strongly supported, not proven** | Consistent with multi-zone, multi-device, rapid-fire pattern; would need vendor documentation to fully confirm |
| This points to a systemic issue with 4-Wheeler RFID tag reading specifically (not a single device fault) | **Strongly supported, not proven** | Pattern is structurally different from the single-device ID 0 case — this looks like a class-of-equipment issue, not a unit-level fault |
| Some of the 52 events at the HSM EXIT door are a minor exception not fully explained by the vehicle-gate theory | **Acknowledged limitation** | Small in volume (0.9%) but not ignored |

---

## How ID 282 differs from ID 0 — side-by-side summary

| | ID 0 | ID 282 |
|---|---|---|
| Total events | 23,827 | 5,827 |
| Concentration | 98.9% at ONE device | 99.1% at 4-Wheeler gates, spread across 7 zones / 12 devices |
| Timestamp pattern | Multiple events per second, continuous all day, 67.7% share exact same second | 70.8% of gaps are 0–5 sec, but spread across different devices — bursty, not constant |
| Most likely explanation | A single malfunctioning sensor/reader | A systemic fault affecting 4-Wheeler vehicle tag readers across multiple zones |
| Scope of the fix | Inspect/replace one specific device | Investigate the 4-Wheeler RFID reader model/firmware used across LTG, TEG, BMG, PHG, ORG |

This distinction matters for the recommendations section — fixing
ID 0 is a single maintenance ticket; fixing the ID 282 pattern is
potentially a fleet-wide equipment or firmware review across all
4-Wheeler gates.

---

> "Initially I grouped CardholderID 0 and 282 together as 'ghost IDs'
> representing system noise. But when I dug into 282 specifically, I
> found a different signature than ID 0. It wasn't concentrated at
> one device — it was spread across seven zones, but almost
> exclusively at 4-Wheeler vehicle gates. I tested whether this could
> be one specific vehicle moving between zones, but when I measured
> the time gaps between consecutive events, 70% happened within 5
> seconds of each other — and over a thousand of those rapid pairs
> were at completely different, physically distant gates. No single
> vehicle could do that. That told me 282 isn't one bad card — it's
> more likely a generic fallback code that multiple different
> 4-Wheeler readers across the facility log independently when a
> vehicle tag fails to read. That reframes the fix: instead of
> investigating one device, this points to a broader review of the
> 4-Wheeler RFID reader hardware or firmware used across multiple
> zones."

---

## What would be needed to fully confirm root cause (beyond this data)

1. Vendor/model documentation for the 4-Wheeler RFID readers
   specifically — is `282` a documented default/error code for this
   reader type
2. Whether all 4-Wheeler readers across zones share the same
   hardware model or firmware version (would explain a shared fault)
3. Maintenance logs for these specific vehicle gates — recent
   firmware pushes, hardware swaps, or known fault tickets
4. A live test — send a vehicle with a known-good tag through one of
   these gates and see whether `282` appears under controlled
   conditions
5. Cross-checking whether `282` ever appears in historical data
   before this date, or only recently — would help date when this
   fault started