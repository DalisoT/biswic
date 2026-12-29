# July + August 2026 Contributions Reconciliation (v3, full)

**Source of truth:** Your two paper contribution lists:
- **July 2026** (first month): 49 entries — 48 K100 + 1 K200 (Mwansa J, paid for 2 months) = **K5,000**
- **August 2026** (second month): 47 paid + 2 K200 + 2 new members (Mphande, MUTALE) = **K5,000 in system** (Chewe J deferred to a follow-up)

**This file:** `full_reconcile_v3.sql` (32 KB, ~815 lines). Replaces the earlier `august_2026_reconcile.sql` (v2).

## What it does

### Step 1 — July 2026

| Action | Count | Notes |
|---|---|---|
| **DELETE** July for 16 founding members not on the Welfare Spartans docx (not in the July paper list) | 16 | `105644 MATE L`, `105550 LUTANGU O`, `106303 NENGUKE R`, `104968 CHILAMBE I`, `105069 CHISHA A V`, `105151 SIANGA C F`, `105217 KABENDE S`, `105328 KANGWA A`, `105334 KANGWA N`, `105469 KUNDA G`, `106542 SAKAUMBA I`, `106645 SILUPYA R`, `1051301 CHUNGU I`, `104783 BANDA J`, `104812 BUPE R`, `106592 SIAMAZOMBA W` |
| **UPDATE** 106140 MWANSA J from K100 → K200 | 1 | The K200 in July covers this month + August (paid in advance) |
| **INSERT** July for any new members | 0 | The 3 new members (105734 Mphande, 106000 MUTALE JACK, 106139 Mwansa Jacob) joined 30 Aug 2026, so they were not in the system for July. Nothing to do. |

**Net result for July:** 49 contribution rows totalling **K5,000** (48 × K100 + 1 × K200).

### Step 2 — August 2026

| Action | Count | Notes |
|---|---|---|
| **DELETE** August for 3 unpaid (per the docx + roster) | 3 | `106140 MWANSA J` (separate from the Chair 106147), `106633 SIKUKA E`, `105346 KAPANGE H` |
| **UPDATE** 2 from K100 → K200 (catches up July arrears) | 2 | `106010 MUTAMBO S`, `105469 KUNDA G` |
| **INSERT** August for the 2 new members | 2 | `105734 Mphande George`, `106000 MUTALE JACK MWABA` |
| **LEAVE ALONE** the Chairman and Vice Chair | 2 | `106147 MWANSA M J` (Chair, paid K100 per your list — was empty on the docx, you confirmed he paid) and `105152 FWOLOSHI T` (VC, same) |

**Net result for August:** 48 contribution rows totalling **K5,000** (46 × K100 + 2 × K200). Chewe J is deferred.

### Step 3 — Verification

Three `SELECT`s at the bottom of the script:
- Every July 2026 row in the system (expected: 49)
- Every August 2026 row in the system (expected: 48)
- Bucket balances (sanity check)

## How to run

1. Open Supabase dashboard → SQL Editor → New query
2. Paste `full_reconcile_v3.sql`
3. Click Run (Ctrl+Enter)
4. Scroll to the bottom of the output — the three verification SELECTs run last

The whole thing is **idempotent** — safe to re-run. Every block uses `IF NOT EXISTS` / `IF contrib_id IS NULL` guards. DELETEs of missing rows are no-ops (a `RAISE NOTICE 'No ... found -- skipping'` is printed).

## ⚠️ Pre-flight: confirm the July state in the app

Before you run, do this quick verification. It tells you whether the script's "delete 16 non-paying July rows" is a real action (the seed's sample July data is in the app) or a no-op (the user's actual July data already replaced the seed):

```sql
-- How many July 2026 contributions are in the system right now?
SELECT
  COUNT(*) AS july_row_count,
  COALESCE(SUM(amount), 0) AS july_total_kwacha
FROM "Contribution"
WHERE year = 2026 AND month = 7;
```

- If `july_row_count` is **62** (or close) and total is **K6,200**: the seed is still there, the script's 16 DELETEs will be real, and the 1 UPDATE on Mwansa J will go through.
- If `july_row_count` is **49** and total is **K5,000**: the actual July list is in the app, the script's 16 DELETEs are no-ops, and the UPDATE on Mwansa J is also a no-op (his K200 is already correct).

Either way, the script is safe. The pre-flight just tells you what to expect in the RAISE NOTICE output.

## ⚠️ Things this script does NOT do (deferred)

- **Chewe J** is a real person (different service number from SSgt Chewe D `104914`). They paid K100 in both July (#39) and August (#44). **The script does not add them.** To do it later:
  1. Add the user (one SQL INSERT into `"User"`, plus a `createUser` call in Supabase for the auth side)
  2. Run two `INSERT` blocks for July and August (pattern is in the script, search for `insert_block`)
  3. Update the verification SELECTs to expect +1 row in each month

  When you have Chewe J's service number, ping me and I'll generate the follow-up.

- **Other months (Jan-Jun, Sep-Dec).** The seed has them all as "everyone paid K100", but no paper lists for them. Run as-is, or generate a "reset to zeros" script if you want the system to reflect reality (no payments) for the unsynced months.

## Files in this folder

| File | Purpose |
|---|---|
| `full_reconcile_v3.sql` | **The main file.** The SQL to paste into Supabase. |
| `august_2026_paid.csv` | 48 paid entries (from the earlier v2), for in-app bulk-import comparison |
| `august_2026_unpaid.csv` | 3 unpaid for August (MWANSA J, SIKUKA E, KAPANGE H) |
| `august_2026_summary.md` | This file |
| `august_2026_reconcile.sql` | v2 (August-only) — superseded by `full_reconcile_v3.sql` |
| `roster.tsv` | The live roster saved for reference |
| `members.tsv` | The Welfare Spartans docx roll parsed |
| `consolidated_audit.csv` | The docx + founding + committee cross-check |
