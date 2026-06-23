# Section 3 — Time & Cost Impact Model (Final)

## Building on Sections 1 and 2

Section 1 established **7,749 genuine denials** (raw 31,576 minus
CardholderID `0`, which was confirmed system noise). Section 2
confirmed these 7,749 are NOT inflated by quick retries — each one
is a real, standalone event. This section translates that confirmed
number into time and cost.

## Objective

The original report only stated a raw denial percentage, with no
sense of real-world cost. This section answers the mentor's
specific request: how much time is lost at the gates, how it lines
up with shifts (A/B/C/Gen), and what a rough cost estimate looks
like — all built as a clearly labeled **assumption-based model**,
not a measured fact.

## Step 1 — Where do the 7,749 genuine denials happen in time?

Hourly distribution showed three clear peaks: **5–6 AM (1,360
events), 1–2 PM (1,657 events), 9–10 PM (1,220 events)** — these
align closely with shift-change windows.

## Step 2 — Shift-wise breakdown

Using the real shift timings (A: 6AM–2PM, B: 2PM–10PM, C:
10PM–6AM, Gen: 9AM–5:30PM), with Gen Shift shown as a separate
overlapping flag (since it overlaps both A and B):

| Shift | Genuine Denials | % of Total |
|---|---|---|
| Shift A | 3,065 | 39.6% |
| Shift B | 3,368 | 43.5% |
| Shift C | 1,316 | 17.0% |
| Gen Shift (overlaps A & B) | 3,823 | 49.3% |
| **Total** | **7,749** | 100% |

Shift B carries the most genuine denials. Gen Shift, despite
overlapping rather than being a separate bucket, accounts for
nearly half of all genuine denials on its own.

## Step 3 — The 5–6 AM peak, examined closely

Breaking down just the 5–6 AM window by zone and denial reason
showed it is overwhelmingly driven by the **same root cause
identified in Section 1**: "Invalid Facility Code" accounts for
1,016 of the 1,360 denials in this window (74.7%), concentrated in
LTG (392) and TEG (312) zones. This is shift-changeover time for
Shift A/C handover — the worst congestion peak is not random, it is
the same fixable issue hitting hardest exactly when the most people
are trying to enter at once.

## Step 4 — Time lost model (assumption-based, with correction)

**The assumption:** each denied attempt costs some amount of time
(the swipe-retry cycle). Since this isn't directly measured in the
data, a sensitivity range was used: 5 / 10 / 15 seconds per denial,
rather than a single guessed number.

**Corrected, verified result (hours lost):**

| Shift | Denials | @ 5 sec | @ 10 sec | @ 15 sec |
|---|---|---|---|---|
| Shift A | 3,065 | 4.26 hrs | 8.51 hrs | 12.77 hrs |
| Shift B | 3,368 | 4.68 hrs | 9.36 hrs | 14.03 hrs |
| Shift C | 1,316 | 1.83 hrs | 3.66 hrs | 5.48 hrs |
| Gen Shift | 3,823 | 5.31 hrs | 10.62 hrs | 15.93 hrs |
| **TOTAL (Full Day)** | **7,749** | **10.76 hrs** | **21.52 hrs** | **32.29 hrs** |

At the middle assumption (10 sec/denial), this facility loses
roughly **21.5 person-hours per day** to genuine badge denials.

## Step 5 — Cost estimate, and the wage-assumption correction

**Initial mistake:** ₹150/hr was first proposed and labeled as a
"low estimate, unskilled/contract labor" rate, without checking it
against any real wage data.

**Verification:** a web search for Jharkhand's official minimum
wage notification showed unskilled labor minimum wage is
**₹11,050–12,168/month**. Converting this to an hourly rate
(÷26 working days ÷8 hours/day) gives approximately **₹53–59/hr**.

**The correction:** ₹150/hr is actually much closer to a **high**
estimate (it implies a ₹31,200/month salary), not a low one. The
wage assumption was restructured into three honestly labeled tiers:

| Tier | Rate | Justification |
|---|---|---|
| **Low** | ₹55/hr | Jharkhand government unskilled minimum wage (verified via official rate data) |
| **Mid** | ₹100/hr | Estimated step up for semi-skilled/contract workers — **not independently verified, flagged as an assumption** |
| **High** | ₹150/hr | Upper bound, e.g. skilled/supervisory staff — this was the original number, now correctly relabeled |

**Final cost table (at 10 sec/denial):**

| Shift | Hours Lost | Cost @ ₹55/hr | Cost @ ₹100/hr | Cost @ ₹150/hr |
|---|---|---|---|---|
| Shift A | 8.51 | ₹468 | ₹851 | ₹1,277 |
| Shift B | 9.36 | ₹515 | ₹936 | ₹1,403 |
| Shift C | 3.66 | ₹201 | ₹366 | ₹548 |
| Gen Shift | 10.62 | ₹584 | ₹1,062 | ₹1,593 |
| **TOTAL (Full Day)** | **21.52** | **₹1,184** | **₹2,153** | **₹3,229** |

## Headline numbers for the report

At the middle assumptions (10 sec/denial, ₹100/hr): genuine badge
denials cost an estimated **~21.5 person-hours and ~₹2,153 per
day**. This is a single-day snapshot (1 May 2026); if this pattern
repeats daily, it would scale to roughly **₹7.86 lakh per year**
(₹2,153 × 365) — though this assumes the pattern is typical, which
has not been independently verified across multiple days.

## What this section does NOT claim

- This is an **estimated, assumption-based model**, not a measured
  fact. The actual time-per-denial and exact wage rates for the
  affected workforce were not directly available in this dataset.
- The ₹100/hr "mid" tier is a reasonable guess, not a verified
  number — only the ₹55/hr "low" tier is backed by an official
  source.
- "Production impact" specifically was not modeled here, since this
  dataset contains badge events only, not production line data. Any
  link between these denials and actual production delay would need
  separate operational data to confirm.
- This is based on one single day of data. Scaling to a yearly
  estimate assumes this day is representative, which has not been
  tested.

----

> "I wanted to translate the raw denial count into something a
> business person could act on — time and cost. I built an
> assumption-based model with a sensitivity range, rather than a
> single guessed number. While doing this, I actually caught two of
> my own mistakes: first, a unit-conversion error where I misread
> minutes as hours, which I fixed by rewriting the query to output
> hours directly so it couldn't happen again. Second, I'd assumed
> ₹150/hour was a 'conservative, low' labor cost without checking
> it — when I looked up Jharkhand's actual minimum wage, I found
> ₹150/hour was almost 3x the real unskilled minimum wage. I
> corrected that into three honestly labeled tiers, with the lowest
> one backed by an actual government source instead of a guess. The
> final estimate is about 21.5 person-hours and ₹1,200–3,200 lost
> per day, depending on the assumption used — small in absolute
> terms, but useful because it's traceable to one specific, fixable
> root cause: the facility code mismatch from Section 1."