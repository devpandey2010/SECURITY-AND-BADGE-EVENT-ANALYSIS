# Security Badge Event Analysis
# Section 1 — Noise vs Signal Classification (Final Version)

## The question this section answers

Of the 31,576 raw denial events recorded on 1 May 2026, how many
represent real, human-relevant access problems — and how many are
artifacts of something else (a broken sensor, a misconfigured
system) that have nothing to do with real people or real security
risk?

This matters because every later calculation in this project (time
lost, cost of fixing badges, risk level) is built on top of this
number. If it's wrong, everything after it is wrong too.

---

## Method

Two specific CardholderIDs stood out immediately because they had a
0% success rate — denied on every single attempt. Real people are
never denied 100% of the time across many attempts; a real badge
occasionally works. This 0% pattern was the starting clue, but each
ID was investigated separately rather than assumed to mean the same
thing, because a 0% rate alone doesn't tell you *why*.

Each suspicious ID was tested against three independent signals:

1. **Denial reason** — what specific error is the system logging?
2. **Device/zone concentration** — is activity at one place, or spread out?
3. **Timing** — is the pattern physically possible for a human, or too fast/too spread out to be real?

---

## Finding 1 — CardholderID `0`

| Signal | Result |
|---|---|
| Denial reason | 99.5% "Invalid Card Format" |
| Device concentration | 98.9% of all its events at ONE device (`JSR-LTG-D27-CR1-Tripod_10_Entry`) |
| Other cardholders at that device | **Zero** — only ID 0 ever appears there |
| Timing | Multiple events fired within the same second, continuously, almost all day |

**Conclusion: Confirmed system noise.** This is a single
malfunctioning device logging phantom "denied" events — not a real
person, not a security risk. **Excluded from genuine analysis.**

---

## Finding 2 — CardholderID `282` and ~50 other short-numbered IDs

While checking CardholderID `0`, a second pattern was noticed: about
50 other cardholder IDs, all in a specific low-number range (252 to
594 — a genuine gap exists in the ID numbers right after 594, with
the next real ID jumping to 6266), also showed a 0% success rate.

The same three-signal test was applied to this group:

| Signal | Result |
|---|---|
| Denial reason | **100%** "Invalid Facility Code" — for ALL ~51 of these IDs, no exceptions |
| Device concentration | Spread across multiple zones and devices (not concentrated like ID 0) |
| Timing | 50 of the 51 IDs show completely human-plausible gaps (tens of minutes to hours between attempts). **One exception: ID 282 itself**, which showed some unusually fast cross-device timing |

**Why this is NOT treated as noise, despite the ID 282 timing
quirk:** Denial reason is the strongest, most specific signal here.
Real, normal cardholders (with typical long-format badge numbers)
are **never** denied for "Invalid Facility Code" — they get
"Invalid Badge" or "Invalid Access Level" instead. The fact that all
51 of these IDs, including 282, share this one exact and otherwise
unused denial reason is a clear, consistent fingerprint — much
stronger evidence than the timing pattern of one ID among the 51.

**Conclusion: This is a real, genuine finding — not noise.** Most
likely explanation: these are real, physical badges issued under a
facility code that this particular access control system doesn't
recognize (e.g. a different site's badge series, or an old/contractor
numbering range never mapped into this system). **Kept in genuine
analysis, as a distinct, named issue: "Facility Code Mismatch."**

---

## Final classification

| Category | Events | Denied | Status |
|---|---|---|---|
| CardholderID `0` | 23,827 | 23,827 | **Excluded** — system noise (device fault) |
| CardholderID `282` + ~50 other short IDs | 6,614 | 6,614 | **Kept** — genuine finding (facility code mismatch) |
| All other cardholders | 58,287 | 1,135 | **Kept** — genuine, normal activity |

---

## The corrected headline number

| | Value |
|---|---|
| Raw denial rate | 31,576 / 88,728 = **35.6%** |
| True (genuine) denial rate | 7,749 / 88,728 = **8.73%** |
| Largest genuine cause | Facility Code Mismatch — 6,614 events = **85% of all genuine denials** |

**The real story is not "most denials are fake, ignore them."**
After removing the one confirmed noise source (ID 0), the true
denial rate is 8.73% — and 85% of that is explained by one specific,
fixable issue: a group of ~51 badges with an unrecognized facility
code.

---

## What is proven vs. what is inferred

| Claim | Confidence |
|---|---|
| CardholderID 0 generates physically impossible event timing at one device | **Proven by data** |
| CardholderID 0 is system noise, not a real person | **Strongly supported** (root cause — e.g. exact hardware fault — would need IT log access to fully confirm) |
| 282 and the other ~50 short IDs share an identical, distinctive denial reason never seen in real cardholders | **Proven by data** |
| This group represents real badges with an unrecognized facility code | **Strongly supported, not proven** (would need the cardholder master database to confirm the badges' actual origin) |

---

> "I started by noticing two cardholder IDs with a 100% denial rate
> — no real person fails every single time. I tested each one
> against three signals: the specific denial reason, how
> concentrated their activity was, and whether the timing was
> physically possible. One ID, '0', failed all three tests — it was
> tied to one single device, fired multiple times per second, and
> was clearly a broken sensor, so I excluded it as noise.
>
> But a second group — including another suspicious-looking ID,
> '282' — told a different story. Their timing was mostly human-
> plausible, and all of them shared one exact, specific denial
> reason — 'Invalid Facility Code' — that real cardholders never
> get. That told me this wasn't noise at all, it was a real,
> distinct population of roughly 51 badges that the system doesn't
> recognize, most likely from an unmapped facility code. So instead
> of discarding them, I kept them in the analysis as their own
> named finding. That changed my headline number from a deceptively
> clean '2% true denial rate' to a more honest 8.7%, with a clear,
> fixable root cause behind most of it."

---

## What would be needed to fully confirm root cause (beyond this data)

1. For ID 0: hardware diagnostic logs for that specific device,
   and a physical inspection of the reader
2. For the facility code group: access to the cardholder master
   database, to check what these ~51 badge numbers are actually
   registered as, and which facility/site issued them
3. Vendor documentation confirming what "Invalid Facility Code"
   specifically checks against in this access control system

## What "Invalid Facility Code" actually means

This term is central to the biggest finding in Section 1, so it's
worth defining precisely instead of leaving it vague.

A badge number isn't just one plain ID — it's typically encoded as
two parts on the card itself:

1. **Facility Code** — identifies *which organization/site* issued
   the card (e.g., a specific Tata Steel plant)
2. **Card/Badge Number** — identifies the *specific individual*
   within that facility

When a reader scans a card, the system first checks whether the
card's facility code matches what that reader/panel is configured
to accept. If it doesn't match, the system rejects the card
immediately with **"Invalid Facility Code"** — without even
checking who the specific person is, because the check fails at
this first step.

**How this differs from the other denial reasons in this dataset:**

| Denial Reason | What it actually means |
|---|---|
| Invalid Card Format | The card data couldn't be read/parsed at all (this was CardholderID 0's signature — a hardware/read failure) |
| **Invalid Facility Code** | The card *is* readable, but it's stamped with a site ID this system doesn't recognize |
| Invalid Badge | The facility code matched fine, but this specific badge number isn't registered/active |
| Invalid Access Level | The badge is valid and recognized, but this person lacks permission for this specific door/zone |

**Why this strengthens the conclusion in this section:** "Invalid
Facility Code" is a specific, well-defined technical check, not a
vague catch-all. This supports treating the 282 + ~50 other short
IDs as **real, physical badges** — most likely issued under a
different facility code than what this particular access system is
configured to accept (for example: badges from a different Tata
Steel site, a contractor/vendor badge series, or an old badge series
from before a system migration that was never re-mapped here).

**What this does NOT confirm:** which of these specific explanations
is correct. That would require checking the cardholder master
database or consulting IT/security — outside the scope of this
badge-event dataset alone.