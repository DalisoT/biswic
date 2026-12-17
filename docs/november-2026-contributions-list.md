# November 2026 contributions - names matched to service numbers

**Prepared 17 December 2026 from the platform's own member register** (`prisma/founding-members.ts`, 67 members)
**and the August, September and October paper lists in** `docs/consolidated-contribution-register-2026-07-to-10.md`.

The import schedule for the platform is `docs/november-2026-contribution-schedule.txt`; Mphande George's December
share is `docs/december-2026-mphande-schedule.txt`.

## Confirmed by the chairman on 17 December 2026

1. **Line 11 "The Treasure" is BANDA L, 104784** - the Treasurer from 1 November 2026. The register has carried two
   Treasurer posts since then: 106302 NEEBA GEORGE and 104784 BANDA L, and line 10 already carries Neeba George.
2. **Lines 3 and 32 are the same man, 106324 NGOMA C.** The second line was a slip on the paper list.

**That second answer is worth K100.** The paper list states a grand total of K3,400, but with one Ngoma line
counted twice the real money is **K3,300**: 31 members at K100 for November, plus Mphande George's K200.

## The list

| # | As written on the paper list | Service number | Name as the platform holds it | Amount | Note |
| --- | --- | --- | --- | --- | --- |
| 1 | The vice Chairman | 105152 | FWOLOSHI T | K100 | Vice Chairman |
| 2 | Sgt chisenga A | 105065 | CHISENGA ABEL | K100 | |
| 3 | Sgt Ngoma c | 106324 | NGOMA C | K100 | |
| 4 | Sgt Kamanga | 105294 | KAMANGA E | K100 | |
| 5 | Sgt siame A | 106593 | SIAME A | K100 | |
| 6 | Sgt kapita s | 105358 | KAPITA S | K100 | CPL on the register |
| 7 | Sgt sinyangwe k | 106691 | SINYANGWE K | K100 | |
| 8 | Sgt mutambo s | 106010 | MUTAMBO S | K100 | CPL on the register |
| 9 | Sgt changwe m | 104905 | CHANGWE M | K100 | |
| 10 | Ssgt neeba G | 106302 | NEEBA GEORGE | K100 | Treasurer |
| 11 | The Treasure | 104784 | BANDA L | K100 | Treasurer from 1 November 2026 - confirmed |
| 12 | Ssgt Ngombe B | 106312 | NG'OMBE B | K100 | |
| 13 | Sgt Tembo R | 106759 | RICHARD TEMBO | K100 | |
| 14 | The Chairman | 106147 | MWANSA M J | K100 | Chairman |
| 15 | Sgt Banda S | 104797 | BANDA S | K100 | not BANDA L (104784) or BANDA J (104783, inactive) |
| 16 | Sgt silume | 106641 | SILUME K | K100 | |
| 17 | Sgt chanda C | 104879 | CHISHIMBA CHANDA | K100 | Secretary |
| 18 | Sgt kasonta R | 105399 | KASONTA L | K100 | the paper lists spell it L |
| 19 | Sgt mwanza w | 106180 | MWANZA W | K100 | |
| 20 | Sgt mwale k | 106075 | MWALE KELVIN KELLY | K100 | CPL on the register |
| 21 | Ssgt mukemba | 105716 | MKEMBA W | K100 | Deputy Treasurer |
| 22 | Cpl siwale S | 106708 | SUCHILILA S | K100 | the same man: August list says Siwale S, September list says Suchilila S |
| 23 | Ssgt kakoma R | 105257 | KAKOMA R | K100 | |
| 24 | Ssgt chewe D | 104914 | CHEWE D | K100 | CHEWE J (104916) is a different man and is not on this list |
| 25 | Sgt mukosha j | 105801 | MKOSHA J | K100 | |
| 26 | Sgt Hatembo A | 106288 | HATEMBO N | K100 | the paper lists spell it N |
| 27 | Chiwala T | 105099 | CHIWALA T | K100 | |
| 28 | Ssgt kasambo | 105370 | KASAMBO P | K100 | |
| 29 | Ssgt chama j | 104865 | CHAMA J | - | **not to be booked** - paid in advance through November already |
| 30 | Sgt chirwa j | 105046 | CHIRWA J | K100 | |
| 31 | Sgt Akapelwa A | 104760 | AKAPELWA A | K100 | |
| 32 | sgt Ngoma | 106324 | NGOMA C | K100 | **the same man as line 3** - a slip on the paper list, booked once |
| 33 | sgt MPhande | 105734 | Mphande George | K200 | split: November K100 + December K100 |
| 34 | Sgt ngandu R | 106366 | NKANDU R | K100 | the paper lists spell it NKANDU |
| 35 | *(empty)* | - | - | - | nothing on the paper |

## The money

| | |
| --- | --- |
| November, on the ledger | 32 rows, **K3,200** (31 members at K100, plus Mphande George's November K100) |
| December, on the ledger | 1 row, **K100** (Mphande George's second half) |
| **Total received for the month** | **K3,300** |
| As written on the paper list | K3,400 - one Ngoma line was counted twice |

## Notes for the record

- **One month per row is the platform's rule.** Mphande George's K200 cannot go in as one row: it credits a single
  month. It is entered as November K100 and December K100.
- **Chama J is excluded** because his November share was already credited forward from the September K300 receipt
  (split into September, October and November on 4 November 2026).
- The importer **skips members who already have that month recorded** and reports them on the result screen, so a
  repeated service number is visible immediately rather than silently double-booked.
- The import carries **no receipt number**, so every row lands with a blank receipt. That is safe: the blank-receipt
  uniqueness bug was fixed on 4 December 2026.
- The last live reading of the November screen (4 November 2026) showed **1 of 52 paid, K100**. Anything recorded
  since then will show up as already paid when the schedule is imported.
- The platform could not be reached from the machine this document was prepared on (Vercel unreachable from this
  network), so the list is matched against the member register and the paper lists rather than a live member screen.

## Recorded on the platform on 17 December 2026

The chairman imported the 32-line schedule with **month 12** by mistake. Every one of the 32 rows was moved to
**November 2026** with the platform's own **Move month** control - one `CONTRIBUTION_MOVED` audit entry each, with
the amount, method, date received and receipt number left untouched - and Mphande George's December K100 was then
imported as the only December row.

| Screen | Now reads |
| --- | --- |
| November 2026 | **33 of 52 paid, K3,300 of K5,200 (63%)** - the 32 moved rows plus CHAMA J |
| December 2026 | **1 of 52 paid, K100 (2%)** - Mphande George only |
| Contributions report | **K21,300 collected**, K39,400 expected, K18,100 in arrears, 54% compliance, 67 members, 213 of 394 member-months paid |
| Buckets | LAND K12,780 - BUSINESS K4,260 - SOFT_LOANS K3,195 - ADMIN K1,065 = exactly 60/20/15/5 of K21,300, the closed buckets K0, drift K0 on all six |

**One thing to note.** The rows still carry **17 December 2026** as the date received, because that is the day they
were entered and the move control deliberately leaves the date alone - the money was received earlier in the month.
The platform has no control for editing a date after the fact. That is the next control worth building.

*Prepared 17 December 2026 from the platform's member register and the July-October contribution register, and
confirmed by the chairman on the same day.*
