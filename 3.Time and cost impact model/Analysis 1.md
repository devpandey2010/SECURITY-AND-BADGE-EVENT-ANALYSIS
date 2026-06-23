# Section 3 — Time & Cost Impact Model

## Building on Section 1 and Section 2

Section 1 established that of 31,576 raw denials, only **7,749 are
genuine** (CardholderID `0` was confirmed system noise and excluded;
the rest — including the "Facility Code Mismatch" group — are real).

Section 2 checked whether some of those 7,749 were just quick,
self-resolving retries (fail once, succeed seconds later). The
answer was no — retries essentially don't happen in this data. All
7,749 genuine denials are real, standalone events.

This section starts from that confirmed number: **7,749 genuine
denials.**

## The objective of this section

The original report only said "35.6% of events were denied" — a raw
count, with no sense of what it actually *costs* anyone. The
mentor's feedback specifically asked for this to be translated into:

- How much time is lost at the gates because of these denials
- Whether this time loss lines up with shift start times (Shift A,
  B, C, Gen) and causes delays
- What this might mean for production/operations

This section exists to make that translation — from a raw event
count into time, and from time into a rough cost estimport — so the
report can say something like "this denial pattern costs
approximately X minutes per day, concentrated mostly in Shift A,"
instead of just "there were 7,749 denials."

## Why we start with the hourly distribution, before any time/cost math

Before calculating "time lost" or "shift delay impact," we first
need to know **when** these 7,749 genuine denials actually happen
during the day. Without that, statements like "this affects Shift A"
or "the 5–6 AM peak is the worst" would just be guesses.

So the very first step in this section is purely descriptive: map
out how the 7,749 genuine denials are distributed across the 24
hours of the day. This becomes the foundation for every later
calculation in this section — the shift-wise breakdown, the peak
congestion analysis, and the time-lost model all build on top of
this hourly view.

## How the assumption-based time model will work (for later steps)

Since we don't have an exact, measured "time per denial" value, this
section will use a clearly labeled **assumption**, not a fact: an
estimated number of seconds lost per denied attempt (covering the
swipe-retry cycle). To avoid overclaiming precision, this will be
tested across a small range (5 sec / 10 sec / 15 sec) rather than
relying on a single guessed number — so the report shows a bounded
estimate, not a falsely exact one.

## What this section does NOT claim

This section will calculate an **estimated, assumption-based** time
and cost impact — not a measured, proven one. Any claim about
production impact will be explicitly labeled as a modeled estimate,
since this dataset only contains badge swipe events, not actual
production line data. The honesty boundary here is the same one
used throughout this project: separate what the data proves from
what is a reasonable, clearly-labeled inference on top of it.

## Plan for this section, step by step

1. Hourly distribution of the 7,749 genuine denials (purely
   descriptive — no time/cost math yet)
2. Map hours to Shift A / B / C / Gen (using the real shift
   timings: A 6–2, B 2–10, C 10–6, Gen 9–5:30) and see which shift
   carries the most genuine denials
3. Zoom into the 5–6 AM peak specifically
4. Apply the assumption-based time-per-denial model (5/10/15 sec
   sensitivity range) to get total time lost, and time lost per
   shift
5. Convert time lost into a rough, clearly-labeled cost estimate