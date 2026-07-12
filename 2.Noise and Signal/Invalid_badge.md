# Security Badge Event Analysis
# Section 13 — Invalid Badge: Security Risk Analysis (Final)

## Building on Sections 1 and 11

Section 1 established that after removing CardholderID `0` (broken
device) and the 52-card facility-code mismatch group, 1,135 genuine
normal denials remained. Section 11 called this the "residual risk"
to monitor going forward.

This section investigates the most security-relevant component of
that residual: the **"Invalid Badge"** denial reason. A card denied
for "Invalid Facility Code" (Section 10) is an IT configuration
issue. A card denied for "Invalid Badge" is different — it means
the badge number is known to the system but is **deactivated or
unregistered.** Someone physically holding and using that card is
a real security concern.

## How big is the Invalid Badge problem?

Among the 1,135 genuine normal denials:

| Denial Reason | Events | Unique Cards |
|---|---|---|
| Invalid Badge | 1,010 | 201 |
| Invalid Access Level | 125 | 61 |

201 distinct cards triggered at least one "Invalid Badge" denial.
This section focuses specifically on the **84 cards with 5 or more
attempts** — repeated use of a deactivated card is a more serious
signal than a single one-off swipe.

## Three behavioral patterns found

The 84 cards were classified by two signals: how long their
attempts were spread across the day, and whether they crossed
multiple zones:

| Pattern | Cards | Total Attempts | What it means |
|---|---|---|---|
| **HIGH RISK** (multi-zone, spread out) | 11 | 111 | Person physically moving across the facility, trying multiple entry points in different zones with a deactivated card across hours |
| **MODERATE** (single zone, spread out) | 43 | 357 | Repeated attempts in one zone across many hours — card likely deactivated but still actively being used |
| **BURST** (≤10 min span) | 30 | 218 | Many attempts within minutes at one gate — likely frantic retry, possibly unaware card was deactivated |

## The security watchlist — 11 HIGH RISK cards

These are the 11 cards that attempted access across **2 or more
zones**, spread over time — meaning someone was actively moving
around the facility and trying multiple entry points with a
deactivated card. This is the most concerning pattern in the entire
dataset.

Most critical case: **CardholderID `152660608`**
- 12 attempts across 2 zones (JMDCP, LTG)
- 8 different devices
- Spread across 15+ hours (6:46 AM to 9:57 PM)
- Someone tried 8 different access points across 2 zones for an
  entire workday with a deactivated card

## Zone distribution

Invalid badge denials concentrate heavily in **LTG zone (391 events,
82 unique cards)** — the facility's highest-traffic zone. BMG (252
events) and PHG (143 events) follow. This matches LTG's overall
dominance in traffic volume but also means the most security-sensitive
monitoring should be concentrated there.

## Time of day

Invalid badge attempts are not uniformly distributed — they spike at
shift-change windows (5–6 AM especially, 179 events in hour 5),
which is consistent with people showing up to work with deactivated
cards during busy handover periods when manual checks are harder
to enforce.

## Conclusion

**This is the most operationally urgent finding in the project —
more urgent than the facility-code mismatch group** (which is an
IT fix) and far more urgent than CardholderID `0` (which is a
device fix). These 84 cards represent real people, physically
present in the facility, repeatedly trying to gain access with
badges that the system has already marked as invalid.

**Recommended actions, in priority order:**
1. **Immediately investigate the 11 HIGH RISK cards** — specifically
   `152660608`, `153359916`, `325351995`, `152660608` and the other
   multi-zone cases. These require security personnel review, not just
   an IT ticket.
2. **Review the 43 MODERATE cards** — these are likely expired or
   recently deactivated badges. Owners should be contacted and issued
   valid replacements or formally offboarded.
3. **The 30 BURST cards** — lower urgency. Most likely people who
   didn't realize their card was deactivated. Standard re-issuance
   process is sufficient.
