# Section 8 — Statistics Layer (Final)

## Building on Section 1

Section 1 claimed several things by inspection — timestamps,
device concentration, denial reason patterns — to argue CardholderID
`0` was a system anomaly, not a real person. This section adds
**formal statistical proof** on top of that inspection-based
reasoning, converting "this looks impossible" into "the probability
of this happening by chance is effectively zero."

## What a p-value means (used throughout this section)

A p-value is the probability of observing a result *this extreme*,
**assuming the null hypothesis (H₀) is true**. A small p-value
means that result would be very rare or unlikely under the null —
so we reject the null hypothesis and conclude something other than
random chance explains the pattern.

**Important boundary:** rejecting H₀ proves the *pattern* is
statistically real — it does not prove the *root cause*. That
distinction is kept throughout this section.

---

## Test 1 — Binomial Implausibility Test

**Question:** Given the normal genuine cardholder denial rate
(~1.95%), what's the probability a real cardholder would be denied
23,827 times in a row with zero successes, purely by chance?

- **H₀:** CardholderID 0 is a normal cardholder; its denials happen
  at the normal baseline rate (1.95%)
- **H₁:** Its denial rate is not explainable by chance

**Result:** log(P) = -93,848.5, meaning P is a decimal point
followed by roughly 40,000 zeros before any non-zero digit —
effectively zero, far beyond any standard significance threshold.

**Conclusion:** Reject H₀. This pattern cannot occur by chance for
a real cardholder under normal conditions.

---

## Test 2 — Two-Proportion Z-Test

**Question:** Is CardholderID 0's denial rate (100%) statistically
different from normal genuine cardholders' rate (~1.95%)?

- **H₀:** Both groups have the same true underlying denial rate
- **H₁:** Their denial rates are different

| Group | n | Denied | Rate |
|---|---|---|---|
| Normal genuine cardholders | 58,287 | 1,135 | 1.95% |
| CardholderID 0 | 23,827 | 23,827 | 100% |

**Result:** Z = 277.23, p-value ≈ 0. For reference, a Z-score
beyond ±3.3 is already considered highly significant (p < 0.001).
Our Z-score is roughly 84 times that threshold.

**Conclusion:** Reject H₀. The difference is extreme and real, not
random noise.

---

## Test 3 — Chi-Square Test of Independence (Zone × Denial Reason)

**Question:** Among the 1,135 residual, genuinely-unexplained
denials (`GENUINE_NORMAL` group), is the denial reason independent
of which zone it happens in?

- **H₀:** Denial reason is independent of zone (no association)
- **H₁:** Denial reason depends on zone

**Result:** χ² = 173.35, degrees of freedom = 9, p-value ≈
1.23 × 10⁻³².

The contingency table shows a clear structural pattern: zones LDC
and NRG show *only* "Invalid Access Level" denials (zero "Invalid
Badge"), while zones AYG, JMDCP, and ORG show *only* "Invalid
Badge" denials (zero "Invalid Access Level"). LTG and BMG show a
mix of both.

**Conclusion:** Reject H₀. Denial reason genuinely depends on zone
— this is a real, structural pattern, not a coincidence.

---

## Summary

| Test | Statistic | p-value | Conclusion |
|---|---|---|---|
| Binomial Implausibility | log(P) = -93,848.5 | ≈ 0 | Reject H₀ |
| Two-Proportion Z-Test | Z = 277.23 | ≈ 0 | Reject H₀ |
| Chi-Square Independence | χ² = 173.35 | 1.23×10⁻³² | Reject H₀ |

All three tests confirm, with formal statistical backing, what
Section 1 found through inspection: CardholderID 0's pattern is not
random chance, and zones genuinely differ in what type of denial
they produce.

---

## What statistics can prove vs. what requires real investigation

Statistics proves the **pattern** is abnormal. It does not prove
the **root cause**. To go from "this is statistically impossible as
normal behavior" to "here is the confirmed mechanical/software
reason," a real root-cause investigation — outside the scope of
this dataset — would be needed:

1. **Raw hardware diagnostic logs** for the specific device/panel
   (e.g. JSR-LTG-D27-CR1), not just the exported event log
2. **Vendor documentation** confirming what triggers a
   "CardholderID = 0" entry in this access control system
3. **Maintenance/change history** — was there a firmware update or
   hardware swap around the time this pattern started
4. **A physical site visit** — test the reader with a known-good
   card and see whether it reproduces the fault live
5. **Security guard input** — do guards stationed at this gate
   report it malfunctioning or behaving unusually

Statistics narrows down *where* to look. It does not replace the
investigation itself.

----

> "Earlier in the project, I identified CardholderID 0 as anomalous
> just by inspecting timestamps and device patterns. For this
> section, I wanted to back that up formally. I ran a binomial test
> asking: if this were a real cardholder with a normal ~2% denial
> rate, what's the probability they'd be denied 23,827 times in a
> row? The answer was effectively zero — a probability with about
> 40,000 leading zeros. I confirmed this with a two-proportion
> Z-test comparing ID 0 against normal cardholders, getting a
> Z-score of 277, far beyond any standard significance threshold. I
> also ran a chi-square test to check whether denial reasons depend
> on zone, which they do — p-value of about 10⁻³². But I was careful
> to draw the line: these tests prove the patterns are statistically
> real, not random — they don't prove the underlying mechanical or
> software root cause. For that, I'd still need device logs or a
> physical inspection, which is outside what this dataset can tell
> me."