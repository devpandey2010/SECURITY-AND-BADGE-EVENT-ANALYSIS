# Section 4 — Sequence & Behavioral Pattern Detection

## Building on Sections 1, 2, and 3

Section 1 confirmed 7,749 genuine denials after removing system
noise. Section 2 confirmed these aren't inflated by retries. Section
3 translated them into time and cost. All of that worked at the
level of individual events.

This section works differently: instead of looking at single
events, it looks at **sequences of events for the same person**,
across the entire genuine cardholder population (24,287 people) —
not just the suspicious IDs already found in Section 1.

## The question this section answers

The mentor's feedback specifically asked for checks on:

- The same card used at multiple distant zones within an
  unrealistic time window
- Card sharing patterns
- Repeated deny-then-allow patterns

This section tests whether any *real, genuine* cardholder (not the
already-excluded noise IDs) shows behavior that is physically
impossible or suspicious — for example, badging in at one zone and
then at a completely different, distant zone too quickly to have
actually traveled there.

## Why this matters

If this pattern exists among genuine cardholders, it would point to
one of two things:

1. **Card sharing** — the same physical card or card number is
   being used by more than one person at the same time, in
   different places
2. **A data or system issue not yet caught** — similar in spirit to
   the ID 0 / facility code findings in Section 1, but appearing
   inside the population we've already called "genuine"

Either way, this is worth checking directly rather than assuming the
genuine population is clean just because it passed the Section 1
noise tests.


## What this section does NOT assume going in

- It does not assume card sharing is happening — it tests for it
- It does not assume the genuine population is fully clean — Section
  1 already showed that assumption can be wrong (the facility code
  group was initially misclassified)
- Any flagged case will be checked against zone distance and travel
  plausibility before being called suspicious, the same way ID 282's
  pattern was checked before drawing conclusions