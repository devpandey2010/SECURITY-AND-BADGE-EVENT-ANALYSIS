# Section 6--Before vs After Correction Modeling (Final)

## Building on Sections 1 and 3

Section 1 found two issues hiding inside the raw 35.6% denial rate:
a single faulty device (CardholderID `0`) and a 52-card "Facility
Code Mismatch" group. Section 3 costed the fix for the second
issue (₹5,200). This section stacks both fixes together into one
before/after table, directly answering the mentor's feedback that
the original report had "no before vs after correction scenario
modelling" and "no residual risk after fix."

## The scenario table

| Scenario | Total Events | Denials | Denial Rate |
|---|---|---|---|
| **BEFORE** (raw, unfiltered) | 88,728 | 31,576 | 35.59% |
| **AFTER Fix 1** (remove device fault — ID 0) | 88,728 | 7,749 | 8.73% |
| **AFTER Fix 2** (also fix Facility Code Mismatch — 52 cards) | 88,728 | 1,135 | 1.28% |

## What each fix actually removes

- **Fix 1** (device repair/replacement): removes CardholderID `0`'s
  23,827 phantom events. This is a hardware fix, not a process
  change — inspect/replace the one device identified in Section 1
- **Fix 2** (badge re-registration): removes the 52 facility-code
  cards' 6,614 denials, at an estimated cost of ₹5,200 (Section 10)

## Residual risk — what's left after both fixes

**1,135 denials remain (1.28% denial rate).** This is the genuine,
irreducible baseline — real cardholders denied for normal reasons
(Invalid Badge, Invalid Access Level) that aren't explained by
either known issue. This is not zero, and it shouldn't be presented
as zero — some level of access friction is expected in any real
facility. **This 1.28% is the number security should monitor going
forward**, not the original 35.6%, since that number was dominated
by two now-explained, now-fixable issues.

## Why this table matters for the report

Without this table, the report would only say "there's a problem"
(35.6% denial rate) without showing what happens if the problem is
fixed. This table makes the value of the analysis concrete: it
shows two specific actions (device repair, badge re-registration)
would reduce the denial rate by over 96% (from 35.59% down to
1.28%), with a small, known, named residual risk remaining — not an
unexplained mystery number.


> "Instead of just reporting a single denial rate, I built a
> before/after table to show the impact of fixing what I found. The
> raw rate was 35.6%, which sounds alarming. After accounting for
> one broken device, it dropped to 8.73%. After also fixing the
> 52-card facility code issue, it dropped further to 1.28% — and
> that 1.28% is genuine, normal access friction, not a system
> problem. This let me tell the business a clear story: two specific,
> low-cost fixes reduce the denial rate by over 96%, and here's
> exactly what's left over afterward for security to keep watching."