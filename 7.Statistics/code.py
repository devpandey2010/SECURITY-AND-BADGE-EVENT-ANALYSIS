# ============================================================
# STATISTICS LAYER 
# ============================================================
# Goal: Add formal statistical proof on top of the inspection-
# based evidence from Section 1. Three tests, each confirming a
# different claim made earlier in the project using only visual/
# manual inspection (timestamps, device counts, denial reasons).
# ============================================================

import math
import sqlite3
import pandas as pd
from scipy import stats
from scipy.stats import chi2_contingency

conn = sqlite3.connect('badge_access.db')


# ----------------------------------------------------------------
# TEST 1 — Binomial Implausibility Test
# ----------------------------------------------------------------
# Question: Given the normal genuine cardholder denial rate, what
# is the probability that a REAL cardholder would be denied 23,827
# times in a row with ZERO successes, purely by chance?
#
# H0: CardholderID 0 is a normal cardholder; its denials happen at
#     the normal baseline rate (~1.95%)
# H1: CardholderID 0's denial rate is NOT explainable by chance

p_denial = 1135 / 58287          # baseline genuine, normal denial rate
n_attempts = 23827               # CardholderID 0's total attempts (all denied)

log_prob = n_attempts * math.log(p_denial)

print("=== TEST 1: Binomial Implausibility ===")
print(f"Baseline genuine denial rate (p): {p_denial:.4f}")
print(f"Observed: {n_attempts} attempts, ALL denied")
print(f"log(P) of this happening under H0: {log_prob:.1f}")
print(f"=> P is effectively 0 (a decimal point followed by ~40,000 zeros)")
print()

# RESULT: log(P) = -93,848.5
# P = e^(-93848.5), far beyond any computer's ability to represent
# as a non-zero number. Reject H0. This pattern cannot occur by
# chance for a real cardholder under normal conditions.


# ----------------------------------------------------------------
# TEST 2 — Two-Proportion Z-Test
# ----------------------------------------------------------------
# Question: Is CardholderID 0's denial rate (100%) statistically
# different from normal genuine cardholders' rate (~1.95%), or
# could this just be random variation?
#
# H0: Both groups have the SAME true underlying denial rate
# H1: Their denial rates are different

n1, d1 = 58287, 1135    # Group 1: normal genuine cardholders
n2, d2 = 23827, 23827   # Group 2: CardholderID 0

p1, p2 = d1/n1, d2/n2
p_pool = (d1 + d2) / (n1 + n2)
se = math.sqrt(p_pool * (1 - p_pool) * (1/n1 + 1/n2))
z = (p2 - p1) / se
p_value_z = 2 * (1 - stats.norm.cdf(abs(z)))

print("=== TEST 2: Two-Proportion Z-Test ===")
print(f"Group 1 (Normal): n={n1}, denied={d1}, rate={p1:.4f}")
print(f"Group 2 (ID 0):    n={n2}, denied={d2}, rate={p2:.4f}")
print(f"Z-score: {z:.2f}")
print(f"p-value: {p_value_z}")
print()

# RESULT: Z = 277.23, p-value = 0.0
# For reference, Z beyond +/-3.3 is already considered highly
# significant (p < 0.001). Our Z-score is ~84x that threshold.
# Reject H0. The difference is extreme and real, not noise.


# ----------------------------------------------------------------
# TEST 3 — Chi-Square Test of Independence (Zone x DenialReason)
# ----------------------------------------------------------------
# Question: Among the residual, genuinely-unexplained denials
# (GENUINE_NORMAL group, 1,135 events), is the denial REASON
# independent of WHICH ZONE it happens in -- or do certain zones
# show a significantly different mix of denial reasons?
#
# H0: DenialReason is independent of Zone (no association)
# H1: DenialReason depends on Zone

query = """
SELECT Zone, DenialReason, COUNT(*) as cnt
FROM genuine_events
WHERE AccessResult = 'Denied' AND EventClass = 'GENUINE_NORMAL'
GROUP BY Zone, DenialReason
"""
df = pd.read_sql_query(query, conn)
pivot = df.pivot_table(index='Zone', columns='DenialReason', values='cnt', fill_value=0)

chi2, p_value_chi, dof, expected = chi2_contingency(pivot)

print("=== TEST 3: Chi-Square Test of Independence ===")
print(pivot)
print(f"\nChi-square statistic: {chi2:.2f}")
print(f"Degrees of freedom: {dof}")
print(f"p-value: {p_value_chi}")

# RESULT: chi2 = 173.35, dof = 9, p-value = 1.23e-32
# Reject H0. Denial reason is NOT independent of zone -- e.g. LDC
# and NRG show ONLY "Invalid Access Level" (zero "Invalid Badge"),
# while AYG, JMDCP, ORG show ONLY "Invalid Badge" -- a real,
# structural pattern, not random distribution.

conn.close()


# ----------------------------------------------------------------
# SUMMARY TABLE
# ----------------------------------------------------------------
# Test                      | Statistic    | p-value      | Conclusion
# --------------------------|--------------|--------------|------------------
# Binomial Implausibility   | log(P)=-93848| ~0           | Reject H0
# Two-Proportion Z-Test     | Z = 277.23   | ~0           | Reject H0
# Chi-Square Independence   | chi2 = 173.35| 1.23e-32     | Reject H0
#
# IMPORTANT BOUNDARY: these tests prove the PATTERNS are
# statistically real, not random. They do NOT prove the ROOT
# CAUSE (e.g. "it's a broken sensor" or "it's a firmware bug").
# Root cause requires the investigation steps outlined below.