# Special General Meeting — Acting Treasurer and Casual Vacancies

**Status: draft notice and resolutions for use now. Prepared 17 December 2026.**

---

## 1. Why this meeting is being called

Four things are true at the same time:

- The Treasurer, **NEEBA GEORGE**, and the Deputy Treasurer, **MKEMBA W**, are both out of the country.
- **BANDA L** is acting as Treasurer and is already a signatory on the bank mandate, but nothing in the
  governing document appoints him to the office.
- The Board stands at **four directors present in Zambia against a quorum of five**.
- **His appointment has never been ratified by a General Meeting, and the platform itself recorded
  that it had to be.**

The governing document is the **Constitution adopted on 19 August 2026**, as amended on 12 October
2026. The by-laws drafted for the March Annual General Meeting are **not in force**: under section
20(2) of the Co-operative Societies Act, No. 20 of 1998, by-laws and amendments to them take effect
only after the Registrar has registered them.

**The outstanding ratification.** BANDA L was made Treasurer through the platform's member edit
screen on **1 November 2026 at 10:39**. The audit log entry for that change reads:

> Role changed: MEMBER -> TREASURER (Constitution Art. 6.4 - requires GM ratification)

The General Meeting ratification the system called for has not taken place. Everything he has done
in the office since 1 November therefore rests on an appointment that the Cooperative's own records
say was incomplete. This meeting supplies that ratification.

## 2. What the Constitution allows

| Article | What it says |
| --- | --- |
| 6.0 | The Board comprises the Chairperson, Vice-Chairperson, CCD, Finance Warrant, Secretary, Treasurer, Deputy Treasurer and three Trustees. **Quorum is five (5) directors.** |
| 6.1(c) | The Deputy Treasurer steps into the Treasurer's role on absence, incapacity or vacancy. With the Deputy also away, there is no successor. |
| — | **No article provides for an acting officer, and none provides for a casual vacancy.** |
| 7.4 | A Special General Meeting may be called by the Chairperson, or on the written request of one-third (1/3) of members, with at least 7 days' notice and a stated agenda. |
| 7.5 | One member, one vote. Simple majority. No voting by proxy. |

A General Meeting is the only body that can close the gap.

## 3. What this meeting can and cannot do

| Item | Can it be done now? |
| --- | --- |
| Appoint BANDA L as acting Treasurer | **Yes.** |
| Elect three Trustees | **Yes.** Article 6.1 provides for three and all three seats are vacant. |
| Elect an Internal Auditor | **No.** That office does not exist in the Constitution. It is created by Article 6.1(b) of the draft by-laws, which are not yet registered. |
| Elect a Finance Warrant | Legally yes — Article 6.1 provides for one and the seat is vacant. **Not recommended.** The Finance Warrant co-signed every bank transaction and could record contributions, which is the opposite of the independent check the Cooperative wants, and the platform now gives that role no power at all. Leave the seat empty until the March AGM replaces it with the Internal Auditor. |

## 4. Notice

> **NOTICE OF A SPECIAL GENERAL MEETING**
>
> The Brothers in Service Welfare, Land and Investment Co-operative Society Limited will hold a
> Special General Meeting on **[DATE]** at **[TIME]**, at **[VENUE / ONLINE JOINING DETAILS]**.
>
> **Agenda**
>
> 1. To appoint a member to act as Treasurer during the absence of the Treasurer and the Deputy
>    Treasurer.
> 2. To elect three (3) Trustees.
> 3. To appoint two members to check the accounts and the audit log each month until an Internal
>    Auditor is elected.
> 4. Any other business.
>
> Issued by the Chairperson on **[DATE]**, at least seven (7) days before the meeting.

## 5. Resolution 1 — Acting Treasurer

> **RESOLVED** that **BANDA L** (service number **104784**) is appointed to **act as Treasurer** of
> the Cooperative, with all the powers, duties and authority of that office, including signing on the
> Cooperative's bank account, voting as a director of the Board, and counting towards the quorum of
> the Board, with effect from **[DATE]**;
>
> and that the appointment ends on the earliest of: the return of the Treasurer, **NEEBA GEORGE**
> (service number 106302), who resumes office on written notice to the Secretary; or the close of the
> next General Meeting.
>
> Proposed by: ______________________   Seconded by: ______________________
>
> Votes for: ________   Votes against: ________   Abstentions: ________
>
> Carried: **YES / NO**

**The effective date should be 1 November 2026, not the date of this meeting.** That is the day his
role was changed, and the day the audit log recorded that the change required General Meeting
ratification. Dating the appointment from this meeting would leave everything he has done since
1 November unratified. If the meeting prefers to confirm the appointment only from today, it should
say so expressly and record why.

## 6. Resolution 2 — Three Trustees

> **RESOLVED** that the following members are elected **Trustees** of the Cooperative for the
> remainder of the current term:
>
> | Name | Service number | Votes for | Elected |
> | --- | --- | --- | --- |
> | [____] | [____] | [____] | YES / NO |
> | [____] | [____] | [____] | YES / NO |
> | [____] | [____] | [____] | YES / NO |

## 7. Resolution 3 — Interim check of the accounts

There is no Internal Auditor until the by-laws are registered, so the acting Treasurer's entries
are currently unchecked. This resolution gives the Cooperative an interim check.

> **RESOLVED** that **[NAME]** and **[NAME]** are appointed to examine the fund reconciliations, the
> administration expenses and the audit log of the Cooperative at the end of each month, and to
> report to the Board and to the next General Meeting, until an Internal Auditor is elected under
> the by-laws; and that neither of them may sign on the Cooperative's bank account, authorise or
> approve any payment or expenditure, record, correct or void a contribution, adjust an allocation
> between funds, or approve a loan.

## 8. What the Secretary must record

- The notice, the agenda and proof that at least 7 days' notice was given.
- The attendance, and that a quorum of one-third of members was present.
- Each resolution in full, the proposer, the seconder and the votes.
- A copy of this document, filed with the minutes.

## 9. The platform and the database

**No change is needed today.** BANDA L already holds the role TREASURER in the platform, which is
what gives him the power to record contributions and to run the finance pages. The platform has no
"acting" concept and none can be added, because the role list is a fixed database type.

Officer roles are changed by SQL, not through the platform, so **a role change does not appear in
the audit log**. The minutes are the record of the appointment.

After the meeting, set the three new Trustees:

```sql
-- Check first: who is about to change
SELECT "serviceNumber", "fullName", role
FROM "User"
WHERE "fullName" IN ('[TRUSTEE 1]', '[TRUSTEE 2]', '[TRUSTEE 3]');

-- Then, only if the list above is exactly the three you elected
UPDATE "User"
SET role = 'TRUSTEE', "updatedAt" = NOW()
WHERE "fullName" IN ('[TRUSTEE 1]', '[TRUSTEE 2]', '[TRUSTEE 3]')
  AND role = 'MEMBER';
```

## 10. When NEEBA returns

The acting appointment ends automatically. Two things must then be done.

**One — the Secretary records it.** NEEBA gives written notice to the Secretary that he resumes
office, and the notice is filed with the minutes.

**Two — BANDA L's role in the platform must be reverted**, or the Cooperative will be back to two
Treasurers. His role before he began acting was **MEMBER**, and two independent records agree. The
roster snapshot taken from the live database on 31 October 2026 lists him as MEMBER
(biswic-august-2026/roster.tsv), and the audit log records a MEMBER_EDITED entry on 1 November 2026
at 10:39 changing his role from MEMBER to TREASURER. He has therefore held the Treasurer role since
1 November 2026. Run:

```sql
-- Check first: this must return exactly one row, and it must be him
SELECT "serviceNumber", "fullName", role
FROM "User"
WHERE "serviceNumber" = '104784';

-- Then revert to the role he held before he began acting. The guard means
-- nothing changes unless the service number, the name and the role all still
-- match, so this cannot touch the wrong row.
UPDATE "User"
SET role = 'MEMBER', "updatedAt" = NOW()
WHERE "serviceNumber" = '104784'
  AND "fullName" = 'BANDA L'
  AND role = 'TREASURER';
```

## 11. What this does not fix

- **The Internal Auditor seat stays empty until the by-laws are registered.** The March AGM adopts
  the by-laws, and the Internal Auditor is elected under Article 6.1(b) of the new by-laws. Until
  the Registrar registers them, Resolution 3 is the only independent check.
- **The Finance Warrant seat stays empty.** It disappears when the new by-laws are adopted.
- **The draft by-laws do not apply yet.** Article 6.11 of the draft, which provides for acting
  officers, only takes effect once the Registrar registers the by-laws. Until then this meeting's
  resolutions are what authorise the arrangement.
