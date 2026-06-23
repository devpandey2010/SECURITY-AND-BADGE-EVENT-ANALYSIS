# Section 5--Badge Renewal: Quantified Scenario (Final)

## Building on Section 1

Section 1 identified 52 distinct CardholderIDs (including 282) in
the "Facility Code Mismatch" group — real badges rejected because
their facility code isn't recognized by this system. The original
report vaguely suggested "mass badge renewal" with no number
attached. This section quantifies it.

## The three questions this section answers

1. **How many cards actually need replacement?** → 52
2. **What does it cost?** → ₹5,200 total, at ₹100/card (rate
   provided by the project guide)
3. **Is this really necessary, or just noise from a faulty
   device?** → tested directly below

## Why these 52 cards, specifically

These are the same 52 IDs from Section 1's "Facility Code Mismatch"
finding — not CardholderID `0`. ID `0` was already proven to be a
single broken device, not a real card, so it's excluded here. The
facility-code group is different: Section 1 showed strong evidence
these are real, physical badges with a wrong facility code — making
replacement/re-registration a genuine fix, not wasted effort on
noise.

## Is it really necessary, or skewed by a faulty device?

Checking how often each of the 52 cards is actually used:

| Priority | Card Count | Total Attempts | % of Volume |
|---|---|---|---|
| High (10+ attempts) | 26 | 6,515 | 98.5% |
| Medium (3–9 attempts) | 15 | 86 | 1.3% |
| Low (1–2 attempts) | 11 | 13 | 0.2% |
| **Total** | **52** | **6,614** | 100% |

Half the cards (26 of 52) are responsible for 98.5% of all attempts
in this group — these are clearly active, real, repeated access
attempts, not one-off errors or device noise. The remaining 26
cards attempted access only a handful of times each, suggesting
lower urgency.

## Conclusion

Badge renewal is genuinely necessary — this is not an artifact of a
faulty device the way CardholderID 0 was. But the fix can be
prioritized rather than treated as one flat task:

- **Fix the 26 high-priority cards first** (₹2,600) → resolves
  98.5% of the actual denial volume in this group
- **The remaining 26 cards** (₹2,600 more) are lower urgency and
  can follow in a second pass

**Total estimated cost: ₹5,200** for all 52 cards, with ₹2,600
addressing the bulk of the real-world impact if prioritized.


> "The original recommendation was just 'mass badge renewal,' with
> no number behind it. I quantified it: 52 specific cards need
> re-registration, costing about ₹5,200 at ₹100 per card. But before
> treating that as final, I checked whether this was genuinely
> necessary or just noise from a faulty device — the way CardholderID
> 0 turned out to be in an earlier section. This group was different:
> half the 52 cards showed repeated, active use, responsible for
> 98.5% of the attempts. So I prioritized the fix — replacing the top
> 26 most-used cards first resolves almost the entire problem, while
> the other 26 are lower urgency. That turns a vague recommendation
> into a costed, prioritized action plan."