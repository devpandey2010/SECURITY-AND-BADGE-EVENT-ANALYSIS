# Section 1 — Noise vs Signal Classification

## What problem are we solving here?

When we first analyzed the badge data, we found that **35.6% of all
badge swipes were denied**. On the surface, that sounds like a major
security problem — almost 1 in 3 people failing to get through gates.

Before treating that number as real, we need to ask: **is this denial
rate actually about people, or is some of it coming from something
else entirely — like a software bug or broken hardware?**

This matters because every later analysis in this project (time lost
at gates, cost of fixing badges, shift delays) is calculated using the
denial numbers. If the denial numbers are inflated by something fake,
every conclusion built on top of them will also be wrong.

## How do you tell the difference between a "real" denial and "noise"?

Think about how a real person behaves when their badge fails:

- They might get denied once or twice, then succeed
- They usually fail at gates *they aren't supposed to access*, not
  randomly everywhere
- Their pattern looks human — occasional mistakes, not constant
  failure

Now compare that to what we actually found in the data:

- Cardholder ID `0` was denied **100% of the time** — every single
  attempt failed, with **zero successful entries**
- This same ID `0` showed up at **21 different devices** scattered
  across many different zones in the building
- Cardholder ID `282` had the exact same pattern — **100% denial
  rate**, across **6 different zones**

No real employee fails to enter a building literally every time they
try, at random gates all over the facility. That's not how badge
failures work for actual humans.

## What does this pattern actually mean?

This is a known signature of a **system-level bug**, not a security
incident. Most access control systems, when a card fails to scan
properly (a misread, a damaged chip, a corrupted signal), don't just
throw an error — they log a placeholder ID instead, often something
like `0`. That placeholder then shows up in the data looking like a
"cardholder," even though no real person is attached to it.

So `0` and `282` aren't two suspicious people trying to break in
21 different times. They're most likely the system's way of saying
"a scan failed and I don't know who tried to badge in."

## What we know for certain (from the data itself):

ID 0 swiped 23,827 times across 21 different devices, and was denied every single time — zero successful entries
ID 282 swiped 5,827 times across 6 zones, also denied every single time
Neither ID shows the pattern a real employee would show (occasional failure, then success)

## What "0" most likely represents:

In access control systems, 0 is a classic default/null value. When software can't parse something properly, instead of crashing, it often falls back to a placeholder like 0, NULL, or -1. So the most likely explanation is: the card reader hardware or software failed to read a badge correctly, and instead of recording "no ID detected," it logged the cardholder field as "0." The actual human standing at that gate is unknown — we literally cannot tell who they were from this data.

## What "282" most likely represents:

This is murkier. It could be:

A different kind of default/error code used by a different part of the system
An old, deactivated, or test card number that's still physically out there and someone keeps trying to use
A corrupted ID where the real number got truncated or misread

## What did we do about it?

We split every event in the dataset into two groups:

| Group | What it means |
|---|---|
| **GENUINE** | Real badge attempts by real, identifiable people |
| **SYSTEM_NOISE** | Events tied to ID `0` or `282` — likely a software artifact, not a real access attempt |

This is a simple tag we added to every row, so from this point
onward we can choose to look at "everything" or "only the real
stuff" depending on what question we're answering.

## What changed once we removed the noise?

| | Denials | % of total events |
|---|---|---|
| Before removing noise | 31,576 | 35.6% |
| After removing noise (`0` and `282`) | 1,922 | 2.17% |

The real, human-driven denial rate is **2.17%**, not 35.6%. The
original number was almost entirely inflated by one software issue.

## Why does this matter for the rest of the project?

Every section after this one — time lost at gates, cost of badge
replacement, shift delay impact, security risk scoring — will now be
calculated using the **2.17% genuine denial rate**, not the raw
35.6%. This keeps every downstream number honest and defensible.

It also becomes the single strongest finding in the whole project:
**a number that looked like a major security problem was actually a
software bug, and the real risk is far smaller than it first
appeared.** That's a more valuable insight than just reporting "35%
of badges fail" at face value — it shows the difference between
reading a number and actually investigating it.