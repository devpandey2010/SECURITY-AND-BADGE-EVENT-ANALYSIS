# Security Badge Event Analysis
# Section 6 — Sequence & Behavioral Pattern Detection (Final)

## Building on Section 1

Section 1 already explained two anomalies: CardholderID `0` (a
broken device) and a "Facility Code Mismatch" group of ~51 IDs
(282 + 50 others). This section deliberately **excludes** both,
scoping only to the `GENUINE_NORMAL` population (24,235 cardholders)
— the people not already explained by an earlier finding — to look
for genuinely new patterns, not re-surface what's already known.

## The question this section asks

Among real, normal cardholders, does anyone show impossible
movement — badging in at one zone, then a different, distant zone,
too quickly to have actually traveled there? This could mean card
sharing, or a new data issue not yet caught.

## What was found

A query checking for consecutive events at different zones within
60 seconds (per cardholder) returned 56 cases across 44 unique
cardholders — a tiny fraction (0.18%) of the 24,235-person genuine
population.

**The key observation (caught while reviewing the raw output):**
these 56 cases were not scattered across random zone pairs. They
were heavily concentrated in just two pairs:

| Zone Pair | Occurrences | Unique Cardholders |
|---|---|---|
| ITS–TEG | 27 | 27 |
| COMCB–ORG | 23 | 12 |
| (4 other pairs) | 6 total | 5 |

The same pair appearing across many different, unrelated people is
not the signature of individual misuse (which would look random and
person-specific) — it's the signature of a **structural issue tied
to the physical layout**, not the cardholders themselves.

## Testing the explanation: are these adjacent zones?

The exact devices involved in each flagged transition were checked
directly. In every case, the pairing was:

- An **Entry** device followed by another **Entry** device, or
- An **Exit** device followed by another **Exit** device

Never a mismatched Entry→Exit pairing. For example:
`TEG-D3-CR2-2_Wheeler_Entry-2 → ITS-D1-CR1-Main_Door_Entry` occurred
10 times, and `ORG-D1-CR1-Tripod_01_Entry → COMCB-D4-CR1-Tripod_02_Entry`
occurred 5 times.

This is consistent with **TEG/ITS and ORG/COMCB being physically
adjacent zones, likely sharing a common junction or walkway**, where
a single person's one physical movement is read by two neighboring
zone's access readers in quick succession — not two separate,
impossible trips.

## Conclusion

**This is not evidence of card sharing or security risk.** It is a
small (56 cases, 0.18% of the genuine population), well-explained
pattern most likely caused by physically adjacent zone boundaries
being logged as two near-simultaneous events. The consistent
Entry-to-Entry / Exit-to-Exit pairing, and the concentration in just
two specific zone-pairs across many different people, both support
this explanation over a security-risk interpretation.

## What is proven vs. inferred

| Claim | Confidence |
|---|---|
| 56 cases exist where the same genuine cardholder crosses zones within 60 seconds | **Proven by data** |
| These are concentrated in 2 zone-pairs (ITS-TEG, COMCB-ORG), not random | **Proven by data** |
| All transitions are Entry→Entry or Exit→Exit, never mismatched | **Proven by data** |
| TEG/ITS and ORG/COMCB are physically adjacent zones | **Strongly supported, not proven** — would need a facility floor plan to fully confirm |
| This is not card sharing | **Strongly supported** — card sharing would more likely show random pairs and mismatched entry/exit patterns, not this structured signature |

> "My mentor specifically asked me to check for impossible cross-zone
> movement that might indicate card sharing. I tested the genuine
> population — after excluding the anomalies I'd already explained —
> for cases where the same person badged into two different zones
> within 60 seconds. I found 56 such cases, but instead of assuming
> they were security risks, I looked at the pattern: they were almost
> all concentrated in just two zone pairs, each appearing across many
> different people, and every single transition was Entry-to-Entry or
> Exit-to-Exit, never mismatched. That told me this wasn't card
> sharing — it's most likely two physically adjacent zones sharing a
> junction, where one person's movement gets logged by both
> neighboring readers. It's a useful finding for facility
> documentation, but not a security concern."

## What would be needed to fully confirm

1. A facility floor plan or zone map, to confirm TEG/ITS and
   ORG/COMCB share a physical boundary
2. Confirmation from security/facilities on whether these zone
   pairs are known to have shared or adjacent access points