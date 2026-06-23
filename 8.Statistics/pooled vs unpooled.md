# Quick Reference — Pooled vs Unpooled Two-Proportion Z-Test

## The core idea

Both formulas test the same thing: "Is the difference between two
group's proportions (p1 vs p2) real, or could it be random chance?"
They differ only in HOW they calculate the standard error (SE) —
the denominator of the Z-score.

Z = (p2 - p1) / SE        <- same formula either way

---

## POOLED formula (use this for the HYPOTHESIS TEST itself)

p_pool = (d1 + d2) / (n1 + n2)

SE_pooled = sqrt( p_pool * (1 - p_pool) * (1/n1 + 1/n2) )

**Why pooled:** Under H0, we ASSUME both groups share one true
proportion. So instead of using two separate variance estimates, we
combine all the data into one shared p_pool, and calculate ONE
variance term using that shared value for both groups.

**Where the (n-1) degrees-of-freedom correction went:** In a
t-test, pooled variance is:
  sp^2 = [(n1-1)s1^2 + (n2-1)s2^2] / (n1+n2-2)
For proportions, variance is always p(1-p) (a known property of
the Binomial distribution, not separately estimated). Substituting
p_pool(1-p_pool) for BOTH s1^2 and s2^2 makes the (n1-1)+(n2-1) in
the numerator exactly cancel the (n1+n2-2) in the denominator —
so the correction disappears algebraically. That's why the
proportion formula skips straight to p(1-p) with no (n-1) anywhere.

**Use pooled for:** the actual hypothesis test (H0: p1 = p2).
This is the standard, textbook-correct choice for testing whether
two proportions are equal.

---

## UNPOOLED formula (use this for CONFIDENCE INTERVALS)

SE_unpooled = sqrt( p1*(1-p1)/n1 + p2*(1-p2)/n2 )

**Why unpooled:** Does NOT assume p1 = p2. Each group keeps its own
observed proportion in its own variance term — no shared/blended
estimate.

**Use unpooled for:** building a confidence interval around the
SIZE of the difference (p2 - p1), typically done AFTER you've
already rejected H0 and want to estimate how big the gap is.

**Edge case to know:** if a proportion is exactly 0% or 100% (like
our CardholderID 0 case, p2 = 1.0), its variance term p(1-p)
becomes exactly 0 — that group contributes zero variance in the
unpooled formula. This can make the unpooled SE artificially small
and the Z-score unrealistically large. This is a known instability
with unpooled SE at the 0%/100% boundary — another reason pooled is
the safer, standard default for the hypothesis test itself.

---

> "I use the pooled standard error for the hypothesis test itself,
> since under H0 we assume both groups share one true proportion —
> so I blend the data into one shared estimate. The unpooled version
> doesn't assume equality and is more appropriate for building a
> confidence interval on the difference afterward. I also know the
> pooled version is more numerically stable when one group's
> proportion is exactly 0% or 100%, since the unpooled formula can
> behave oddly there — a proportion of exactly 1.0 has zero
> variance in its own term, which artificially shrinks the unpooled
> SE."

## Numbers from our actual project (for quick recall)

Group 1 (Normal cardholders): n=58,287, denied=1,135, p1=1.95%
Group 2 (CardholderID 0):     n=23,827, denied=23,827, p2=100%

Pooled SE   = 0.003537   ->  Z = 277.23
Unpooled SE = 0.000572   ->  Z = 1713.18   (artificially inflated,
                                             due to p2=100% edge case)

Reported result: Z = 277.23 (pooled), p-value ~ 0 -> reject H0