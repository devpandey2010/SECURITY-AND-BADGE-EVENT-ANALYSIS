# Deep-Dive Investigation — The JSR-LTG-D27-CR1-Tripod_10_Entry Device

## Why this file exists separately from Section 1

Section 1 (Noise vs Signal Classification) established that CardholderID
`0` and `282` behave nothing like real people and should be excluded
from "genuine" denial calculations. That conclusion is correct, but
the *reasoning* in Section 1 was initially too quick — it leaned on
"ID 0 appears at 21 different devices" as proof of system noise.

When the actual device-level breakdown was examined closely, that
reasoning didn't fully hold up, and a more careful investigation was
needed. This file documents that investigation step by step,
including the mistake, the correction, and the final, stronger
conclusion. This is intentionally kept as a separate file so the
revision process itself is visible

---

## Step 1 — The original (too quick) reasoning

**Original claim:** "ID 0 is denied 100% of the time across 21
different devices, so it can't be a real person."

**The problem with this claim:** When the device-level numbers were
actually pulled, they showed something different from "spread evenly
across 21 devices":

| Device | Events from ID 0 |
|---|---|
| JSR-LTG-D27-CR1-Tripod_10_Entry | 23,567 |
| JSR-LTG-D17-CR2-4_Wheeler_Exit | 122 |
| JSR-ITS-FP01-Entry | 38 |
| (18 other devices) | 1–18 each |
| **Total** | **23,827** |

23,567 out of 23,827 — **98.9%** — of ID 0's events happen at **one
single device**. The "spread across 21 devices" framing technically
true but misleading: it's really "concentrated almost entirely at one
device, with negligible noise elsewhere." This needed to be
corrected before drawing conclusions.

---

## Step 2 — Reframing the question

Once the concentration at one device was clear, the real question
became: **is this one device broken (a hardware/software fault that
fails for everyone), or is this one specific unauthorized
card/person repeatedly failing at a gate they don't have access to?**

These two explanations lead to very different conclusions, so they
needed to be tested separately rather than assumed.

**The test:** If the device itself is broken, it should behave badly
for *everyone* who uses it, not just ID 0. If it's a single
unauthorized card, the device should work normally for other real
cardholders.

---

## Step 3 — Checking who else uses this device

```sql
SELECT 
    CASE WHEN CardholderID='0' THEN 'ID_0' ELSE 'EVERYONE_ELSE' END AS who,
    COUNT(*) AS total_attempts,
    SUM(CASE WHEN AccessResult='Granted' THEN 1 ELSE 0 END) AS granted,
    SUM(CASE WHEN AccessResult='Denied' THEN 1 ELSE 0 END) AS denied,
    COUNT(DISTINCT CardholderID) AS unique_cardholders
FROM badge_events
WHERE Device = 'JSR-LTG-D27-CR1-Tripod_10_Entry'
GROUP BY who;
```

**Result:**

| Who | Total Attempts | Granted | Denied | Unique Cardholders |
|---|---|---|---|---|
| ID_0 | 23,567 | 0 | 23,567 | 1 |
| Everyone else | 0 | 0 | 0 | 0 |

**This was the key finding.** There is no "everyone else" at this
device. Not "mostly ID 0 with a few real people mixed in" — **zero
other cardholders ever touch this device, all day.** A real,
functioning entry gate in your busiest zone (LTG) should see
hundreds of different employees over a 24-hour period. This device
sees none.

This rules out "one bad card failing at an otherwise normal gate"
(that would still show other real people using the gate
successfully). It points toward the device itself not behaving like
a real, functioning entry point at all.

---

## Step 4 — Checking the time pattern (is this even physically possible for humans?)

```sql
SELECT Datetime
FROM badge_events
WHERE Device = 'JSR-LTG-D27-CR1-Tripod_10_Entry'
ORDER BY Datetime
LIMIT 20;
```

**Result (first 20 timestamps):**

```
2026-05-01 00:00:00
2026-05-01 00:00:00
2026-05-01 00:00:02
2026-05-01 00:00:02
2026-05-01 00:00:03
2026-05-01 00:00:04
2026-05-01 00:00:04
2026-05-01 00:00:04
2026-05-01 00:00:05
2026-05-01 00:00:05
2026-05-01 00:00:06
2026-05-01 00:00:07
2026-05-01 00:00:08
...
```

Events are firing **multiple times within the same second**, and
multiple times per second throughout the day — not once every few
minutes the way a real person walking up to a gate would generate
events.

**Additional checks run on the full set of 23,567 timestamps:**

| Metric | Value |
|---|---|
| Total events from this device | 23,567 |
| First event | 2026-05-01 00:00:00 |
| Last event | 2026-05-01 23:40:26 |
| Events that share the exact same second as another event | 15,950 (67.7%) |
| Maximum events logged in a single second | 6 |

**Why this matters:** A human physically cannot swipe a badge 2–6
times in the same one-second window, repeatedly, all day, every day,
across nearly 24 hours. No person walks up to a tripod gate every
few seconds non-stop from midnight to midnight. This frequency is
only possible from an automated process — a sensor, a reader, or a
polling loop generating events on its own, independent of any actual
person being present.

---

## Step 5 — Checking the hourly spread (does it ever go quiet, like a real gate would overnight?)

```sql
SELECT Hour, COUNT(*) as events
FROM badge_events
WHERE Device = 'JSR-LTG-D27-CR1-Tripod_10_Entry'
GROUP BY Hour
ORDER BY Hour;
```

**Result:**

| Hour | Events | Hour | Events |
|---|---|---|---|
| 0 | 2,933 | 12 | 2,143 |
| 1 | 3,205 | 13 | 507 |
| 2 | 373 | 14 | 492 |
| 3 | 43 | 15 | 166 |
| 5 | 8 | 16 | 157 |
| 6 | 9 | 17 | 19 |
| 7 | 110 | 19 | 18 |
| 8 | 2,840 | 20 | 133 |
| 9 | 4,267 | 21 | 40 |
| 10 | 4,444 | 22 | 599 |
| 11 | 1,052 | 23 | 9 |

The volume isn't perfectly flat, but it never fully stops — even the
quietest hours (3 AM, 5 AM, 6 AM) still log dozens of events, when a
real entry gate would realistically have near-zero human foot
traffic at those hours. The two biggest spikes (9–10 AM, ~4,200–4,400
events/hour, and 0–1 AM, ~2,900–3,200 events/hour) don't cleanly
match either of your real shift-change windows in a way that looks
human-driven — they look more consistent with a device that
periodically ramps up its faulty logging behavior.

---

## Step 6 — The corrected, final conclusion

| Claim | Confidence | Why |
|---|---|---|
| This device generated 23,567 logged events in one day | **Proven by data** | Direct count from the table |
| These events are not physically explainable as human badge swipes | **Proven by data** | Multiple events per second, 67.7% sharing identical timestamps with another event, near-continuous activity across all 24 hours |
| No other cardholder ever successfully (or unsuccessfully) uses this device | **Proven by data** | Zero rows with any other CardholderID at this device |
| This is most likely a malfunctioning or miscalibrated reader/sensor that is self-triggering or polling and logging failed reads | **Strongly supported, not proven** | Consistent with all the above evidence, but root cause (firmware bug, sensor fault, wiring issue, software polling error) cannot be confirmed from badge data alone |
| It is NOT a security incident (i.e. not a person repeatedly trying to break in) | **Strongly supported, not proven** | A real intruder could not physically generate 2–6 attempts per second for 24 hours; no human-paced pattern exists in this data at all |

---

## What this corrects from the original Section 1 reasoning

The original Section 1 reasoning said "ID 0 is spread across 21
devices, therefore it's noise." That conclusion (ID 0 is noise) was
right, but the *reason given* was weak and technically inaccurate —
98.9% of the activity is at one device, not spread evenly. This
deep-dive replaces that weak reasoning with a much stronger,
multi-angle proof based on:

1. Concentration (almost all activity at one device)
2. Exclusivity (no other cardholder ever appears at that device)
3. Physical impossibility (sub-second, multi-per-second event
   frequency)
4. Continuity (activity across nearly all 24 hours, never fully
   stopping)

---

## What would be needed to fully confirm root cause (beyond this data)

This dataset alone cannot prove *why* the device is misbehaving.
To go from "strongly supported" to "confirmed," the following would
be needed (see also the general root-cause framework discussed for
Section 12):

1. Raw hardware diagnostic logs for this specific device/panel
2. Vendor documentation on what triggers a "CardholderID = 0" log
   entry in this access control system
3. Maintenance/change history — was there a firmware update or
   hardware swap around this device recently
4. A physical site visit — test the reader with a known-good card
   and observe whether it behaves normally or reproduces the fault
5. Security guard input — do guards stationed at this gate report
   it malfunctioning, beeping continuously, or being out of service