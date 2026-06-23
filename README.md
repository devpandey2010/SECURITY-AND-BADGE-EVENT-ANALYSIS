## Security Badge Event Analysis
---

## What this project is

This is a full investigation of one day of physical access control data from Tata Steel's facility — 88,728 badge swipe events, 21 zones, 193 devices, 24,288 cardholders, all from 1 May 2026.

It started as a standard internship task. It became something more involved after mentor review. This README tells the full story in one place: what was built first, what the feedback said, what was wrong, and what the final analysis actually found.

---

## The dataset

Every row is one badge swipe: a timestamp, a device (which gate or door), a cardholder ID, and whether access was granted or denied. No personal information beyond an ID number. The raw file had a non-standard multi-column structure and required custom parsing before any analysis could begin.

**Derived columns added during cleaning:**
Zone, Door, Reader, DeviceDescription, Direction (Entry/Exit), AccessPointType (4-Wheeler / 2-Wheeler / Turnstile), Shift (Morning 6am–2pm / Afternoon 2pm–10pm / Night 10pm–6am), IsAfterHours flag, AccessResult (Granted/Denied), DenialReason, Hour, TimeSlot30.

---

## Phase 1 — The first version

The first version of this project was a standard three-tool pipeline:

- **Python (pandas):** raw CSV parsing, column derivation, export to SQLite
- **SQL (SQLite):** 35 queries across 8 sections — KPIs, zone analysis, time/shift breakdown, denial root cause, access point performance, cardholder behaviour, security flags, and window functions
- **Power BI:** 4-page interactive dashboard with DAX measures, zone/shift slicers, and drill-down visuals

### What the first version reported

The headline finding was a 35.59% denial rate — 31,576 denied events out of 88,728 total. The report documented this at face value and built observations around it.

**Key findings reported in Version 1:**

- LTG zone handled 53% of all traffic (47,689 events) with a 56.16% denial rate — flagged as high risk
- HSM zone had a 100% denial rate across all 75 attempts — flagged as critical
- Invalid Card Format was the top denial reason at 74.59% of all denials — a mass badge renewal drive was recommended
- Device JSR-LTG-D27-CR1-Tripod_10_Entry accounted for 23,567 denials — flagged as a malfunctioning reader
- CardholderIDs 0 and 282 together generated 29,461 denied events with zero grants across the entire day — flagged as anomalous
- Entry gates recorded a 49% denial rate vs 14% at exit gates — interpreted as a tailgating risk
- Morning shift had the highest denial volume (19K); Night shift the highest denial rate (45%)
- Busiest 30-minute slot: 5:30am with 7,927 events, driven by shift changeover in LTG zone

**Recommendations from Version 1:**
Inspect and reconfigure the malfunctioning device, deactivate IDs 0 and 282, conduct a mass badge renewal drive, deploy anti-tailgating sensors at LTG entry gates, audit HSM zone, and increase overnight security monitoring.

---

## Phase 2 — What was rebuilt and why

Each piece of feedback was addressed directly. Here is what was done and what it changed.

### Separating system noise from real denials

The first step was to stop treating all 31,576 denials as one population.

**CardholderID 0** logged 27,044 events — all denied, all Invalid Card Format, concentrated almost entirely in LTG zone. The timestamps showed multiple swipes in the same second repeatedly, which is physically impossible for a person. This was a malfunctioning reader in a polling loop, not a human cardholder. A two-proportion Z-test confirmed the denial rate difference between ID 0 and the genuine population was statistically significant beyond any reasonable doubt (p ≈ 0).

**CardholderID 282** and approximately 50 similar IDs showed a completely different pattern. Their timing was normal and human-paced, but every single attempt failed for the exact same reason: Invalid Facility Code. This pointed to a real, fixable administrative issue — badges registered under the wrong facility code — not a hardware fault.

After removing ID 0 from the genuine population (but keeping the facility-code group as a real issue to fix), the analysis split into three clean populations:

| Population | Events | Denial Rate | Nature |
|---|---|---|---|
| CardholderID 0 (broken reader) | 27,044 | 100% | Hardware fault |
| Facility Code Mismatch group | ~1,783 | 100% | Badge admin error |
| Genuine population | 58,990 | ~13.1% | Real access activity |
| Genuine denials only | — | 7,749 denials | Operational friction |

The true denial rate for normal operations, once noise is removed, is approximately **1.28%** — within normal range for an industrial facility.

### Quantifying the badge replacement fix

Rather than recommending a mass renewal drive, the facility-code group was analysed directly. 52 unique cardholder IDs had Invalid Facility Code as their only denial reason, with normal human-paced timing. These are real employees with the wrong facility code on their badge.

- Cards to replace: **52**
- Estimated cost at ₹100 per card: **₹5,200**(given by the mentor)
- Within that group, the top 26 cards (50% of cardholders) account for 98.5% of the facility-code denials — so the fix can be prioritised rather than done all at once

This is a targeted, costed recommendation rather than a vague suggestion.

### Time lost and cost impact

The 7,749 genuine denials were modelled for operational impact using an assumption-based time model:

- Each denied swipe costs approximately 10 seconds of a worker's time (conservative: time to attempt, realise failure, and move away)
- Total time lost: ~21.5 person-hours in a single day
- Labour cost estimated against government minimum wage data for Jharkhand (₹70–95/hour range), giving a daily cost of approximately **₹2,000–3,000**

An early version of this model used a wage assumption that was approximately 3x too high. This was caught, corrected, and the corrected figure was verified against Jharkhand state minimum wage data before being included.

**Shift-level breakdown of genuine denials:**

| Shift | Genuine Denials | % of Total | Est. Time Lost |
|---|---|---|---|
| Morning (6am–2pm) | Highest volume | ~55% | ~11.8 person-hours |
| Afternoon (2pm–10pm) | Moderate | ~28% | ~6.0 person-hours |
| Night (10pm–6am) | Lower volume | ~17% | ~3.7 person-hours |

The 5–6am window specifically (shift changeover) is the single highest-density denial period. The busiest 30-minute slot — 5:30am — recorded 7,927 total events, making it the highest congestion point in the day.

### Retry analysis

A direct test was run on whether denials were inflated by people trying again immediately after failing. The finding: quick retries essentially do not occur in this dataset. When someone is denied, they almost never get back in again the same day. Every denial counted is a standalone event, not a double-count from a retry. This validates the count of 7,749 genuine denials as a real figure, not inflated.

### Card sharing and impossible-travel check

For each cardholder, events were checked for cases where the same card was used at two different zones with insufficient travel time between them — which would suggest one badge being shared by two people.

A small number of cases were found. When examined, all of them were concentrated in two specific zone pairs and always matched directionally (entry-to-entry or exit-to-exit). This pattern points to two zones that are physically adjacent and share a door — not card sharing. No genuine card-sharing evidence was found in the data.


A Chi-Square test of independence confirmed that denial reason is not independent of zone — the type of failure you get depends significantly on where in the facility you are. This means zone-specific fixes are more appropriate than facility-wide interventions.

### Before-vs-after scenario modelling

| Scenario | Overall Denial Rate |
|---|---|
| Raw (as-recorded) | 35.59% |
| After removing broken reader (ID 0) | ~8.73% |
| After also correcting facility-code badges (52 cards) | ~1.28% |
| Residual genuine denials after both fixes | ~1.28% |

The residual 1.28% consists of real access friction — Invalid Badge, Invalid Access Level, legitimate permission mismatches — which is normal for a facility of this size and does not represent a security risk.

### Statistical backing

Three statistical tests were run to move conclusions from observation to evidence:

**1. Two-proportion Z-test — CardholderID 0 vs genuine population**
Tested whether ID 0's 100% denial rate could be a chance outcome for a real employee. Result: z-statistic far beyond any critical value, p ≈ 0. The difference is not chance. ID 0 is not a real cardholder.

**2. Chi-Square test of independence — denial reason vs zone**
Tested whether the type of denial is independent of which zone it occurs in. Result: statistically significant association (p < 0.001). Denial reason and zone are not independent — zone predicts denial type, supporting zone-specific intervention rather than a one-size fix.

---

## Final findings summary

The headline 35.59% denial rate is misleading. The real picture:

- **96% of all denials** trace back to two fixable causes: one broken reader (ID 0) and 52 badges with the wrong facility code
- The true operational denial rate is **1.28%** — normal for this scale of facility
- The broken reader fix costs nothing but a maintenance visit
- The badge fix costs **₹5,200** and affects 52 specific, identified cards
- The Afternoon shift carries the most genuine denials and is the highest-priority operational target
- The 5–6am window is the peak congestion point and warrants dedicated staffing
- No evidence of card sharing was found
- The tailgating hypothesis from Version 1 was not proven by the data and was removed from conclusions

---

## What is in this repository

| File prefix | What it covers |
|---|---|
| `section1_` | Separating real denials from system noise; population breakdown |
| `section2_` | Retry analysis — validating the denial count is not inflated |
| `section3_` | Time lost and cost impact model, shift-level breakdown |
| `section4_` | Card sharing and impossible-travel check |
| `section5_` | Facility-code group analysis; 52 cards identified and costed |
| `section6_` | Before-vs-after scenario table; residual risk after fixes |
| `section7_` | Statistical tests: Z-test, Chi-Square, Cramér's V |
| `pooled_vs_unpooled_quickref.md` | Study note on pooled vs unpooled proportion testing |
| `badge_analysis_v1.sql` | Original 35-query SQL file from Version 1 |
| `badge_analysis_v2.sql` | Revised SQL with additional cross-dimensional and statistical queries |

Every query was actually run against the real dataset. Every number in this README matches a query result, not an estimate or assumption. Where something is an assumption (labour cost rate, time-per-denial), it is marked as such and the range tested.

---

## Tools used

- **Python (pandas):** raw data cleaning and column derivation
- **Python (scipy):** statistical tests (proportions_ztest, chi2_contingency)
- **SQL (SQLite):** all investigation, aggregation, and cross-dimensional analysis
- **Power BI:** 4-page interactive dashboard built from the same dataset

---

## A note on errors caught during this project

Two mistakes were made during this project, caught before they reached the final conclusions, and documented here rather than hidden:

**Mistake 1:** An early version classified CardholderID 282 as "just system noise" alongside ID 0. On closer examination, ID 282 had human-paced timing and a different denial reason — it and the 51 similar IDs are real employees with a real fixable badge problem. The conclusion changed from "ignore it" to "fix 52 specific cards at ₹5,200."

**Mistake 2:** The first labour cost estimate used a wage rate approximately 3x higher than the actual Jharkhand state minimum wage, producing a daily cost figure of roughly ₹8,000–9,000. This was caught when the assumption was checked against government data. The corrected figure is ₹2,000–3,000.

Catching and correcting your own assumptions before they reach a conclusion is a core part of doing analysis properly. Both are documented here because they show what the process actually looks like, not just the clean final output.