# Covering note — the by-laws drafted for the Annual General Meeting

**File this note with the meeting papers. It is not part of the by-laws and is not voted on.**

---

## 1. Two documents, and which one the meeting is voting on

| Document | What it is |
| --- | --- |
| docs/bylaws-consolidated-2026.md | The Constitution of 19 August 2026 with the 29 amendments applied, plus the corrections that follow from them. **Keep it as the record of what the amendments did.** |
| docs/bylaws-2026-agm-draft.md | **This is the one for the AGM.** A clean set of by-laws written from what the Cooperative actually does today, with the obsolete provisions removed. |

If the Annual General Meeting adopts the draft, the Constitution of 19 August 2026 is replaced in its
entirety and the consolidated document becomes history. If the meeting does not adopt it, the
Consolidated Constitution with its 29 amendments remains the working document.

---

## 2. What was removed, and why

Everything in this table was in the Constitution adopted on 19 August 2026 and is not in the draft.

| Removed | Why |
| --- | --- |
| **Article 5, Welfare Payouts** — the K8,000 funeral cap, the K3,000 medical cap, the one-payout-a-year rule, the Year 1–2 versus Year 3 split | The Funeral and Medical funds were closed by the General Meeting on 12 October 2026 and the claims feature was removed from the platform on 2 November 2026. The article promised money that does not exist. |
| **The Education Levy** (3%, children's school needs) | Closed on 12 October 2026. It was also never the education and training provision the Act requires — it was member welfare wearing an education label. Replaced by a real Article 5. |
| **The 50 / 20 / 15 / 8 / 4 / 3 allocation table** | Replaced by the 60 / 20 / 15 / 5 that the General Meeting passed on 12 October 2026 and the platform runs. |
| **"welfare, savings, and capital accumulation society"** | The Cooperative takes no deposits and is not a credit union. Article 1.5 says so expressly. |
| **"With 67 members the total monthly inflow is K6,700, and the total annual inflow is K80,400"** | A live figure inside a constitution goes stale the moment anyone joins or leaves. |
| **"67 equal residential portions ... Total: 68 plots"** | Same problem, and seven of the 67 have never paid a single Kwacha. |
| **The four placeholders** — [Unit Name], [venue], [Month], [Country] | They were still in a document the members had already adopted. |
| **"on the active payroll"** in the eligibility article | It contradicted the retirement article, which lets a retiring member keep full membership rights. |
| **"no voting rights"** for non-resident members | Section 29(2) of the Act gives every member one vote. Stripping the vote from a class of members would be refused. |
| **The Funeral Payout Cap** in the protected-provisions article | The cap no longer exists. |
| **"Any cash reserves shall be distributed equally among members"** on dissolution | A reserve fund is the indivisible property of the society and cannot be handed out. |
| **The Welfare Claims Officer** | There is no claims module any more. The role survives only as a label in the software. |
| **Charity projects** | The database table and a navigation entry exist, but there is no module behind them. By-laws should not describe a feature the Cooperative does not have. |

---

## 3. What was added, and why

| Added | Why |
| --- | --- |
| **1.6 Registered Office** | Section 21 requires the by-laws and the list of members to be open to inspection at the registered office, and nothing said where it was. |
| **1.7 Area of Operation** | Required by the Schedule to the Act. |
| **2.7 Entrance Fee and Annual Membership Fee** | Required by the Schedule. The old exit article referred to "the entrance fee, if any" but no amount existed anywhere. |
| **3.6 Correction of Contribution Records** | This is how the Cooperative actually works now — move a contribution to another month, split it, void it, restore it, correct the date received, adjust an allocation. It is also the clause that stops anyone editing the database by hand. |
| **4.5 Reserve Fund** | Required by the Schedule. |
| **4.6 Transfer Between Funds** and **4.7 Administration Expenses** | The platform does both. The 2026 Constitution mentioned neither. |
| **Article 5, Education, Training and Advisory Services** | Section 10(b)(ii) — the Registrar registers by-laws only if they make adequate provision for education, training and advisory services to members. This uses the learning programme the Cooperative already runs. |
| **6.9 Remuneration** | Required by the Schedule. |
| **6.10 Sub-Committees and Appointed Offices** | The platform has a Land Search Committee, a Business Sub-Committee, a Finance Sub-Committee, a Lending Sub-Committee, an Internal Auditor and an IT and Communications Lead. Not one of them appeared in the Constitution. |
| **6.11 Acting Officers and Casual Vacancies** | Neither the 2026 Constitution nor this draft said what happens when an officer is away and his Deputy is away as well. In December 2026 the Treasurer and the Deputy Treasurer were both out of the country, a member acted as Treasurer with no provision behind him, and the Board stood at four directors present against a quorum of five. |
| **7.6 Attendance**, **7.7 Minutes and Action Items** | The platform records attendance and tracks action items with an owner and a due date. The Constitution only stated a duty. |
| **7.10 Quorum** | The 2026 Constitution set a quorum for the monthly meeting only. Nothing required one at a quarterly, annual or special meeting, so a resolution could be passed by any number of members and challenged afterwards. This article sets one-third of members for every meeting under Article 7, and says plainly that a resolution passed without a quorum is of no effect. |
| **8.9 Land Register**, **9.6 Business Records** | The platform tracks land opportunities, purchases and plots, and business transactions and decisions. |
| **10.7 Exit Statement** | Every exit needs a written statement. See docs/member-exit-accounting.md. |
| **11.6 Internal Audit**, **11.7 Reconciliation** | The Internal Auditor role exists with no constitutional basis. The monthly reconciliation of each fund against its transaction ledger is the control that catches errors early, and nothing required it. |
| **14.7 The Electronic Platform** | The most important addition. It makes the platform's records the books of the Cooperative, requires every change to be attributed and preserved in an audit log that cannot be altered, and forbids changing the records except through the platform's own controls. |
| **14.8 Documents**, **14.9 Events** | Both exist on the platform with version history and RSVPs. |

---

## 4. What was changed to match what the Cooperative actually does

| Subject | 2026 Constitution | This draft | Why |
| --- | --- | --- | --- |
| Two-signature threshold | K5,000 | **K1,000** | The platform enforces K1,000. Two documents that disagree about who can move money is a control failure, not a technicality. |
| Routine operating authority | K5,000 (Finance Warrant) | **K1,000** (Treasurer) | The Finance Warrant is gone; the Treasurer now heads finance. |
| Attendance | "9 out of 12 monthly meetings" | **75% required, below 50% referred for review** | The same rule, expressed the way the platform measures it. |
| Admission | No lock | **No admission until the Cooperative is registered** | The platform enforces it and section 25 of the Act supports it. It lifts automatically on registration, with no further resolution. |
| Rights before the first payment | Silent | **No rights until the first contribution is recorded** | The platform gates sign-in on it. Section 25 says a member's rights begin only after the membership amount is paid. |
| "The Committee" | Committee | **Board of Directors**, with "the Committee" kept as a cross-reference | The Act's term, without losing anyone. |
| Land density | Silent | **About 45 portions per hectare (about 450 square metres each)** | The platform's figure. |
| Soft loans | No article at all, although the platform cites "Constitution Article 5.5" | **Article 6.8** | The platform was built against a different draft of the Constitution. The loans are real; the article now exists. |

---

## 5. Decisions the Annual General Meeting should confirm

**5.1 The 30% / 70% exit split — and that it is a softening.** The 2026 Constitution gave a
withdrawing member no cash refund at all and took everything from an expelled member. These by-laws
pay 30% in both cases. Say this out loud before the vote.

**5.2 The Internal Auditor replacing the Finance Warrant.** The Finance Warrant co-signed every bank
transaction, authorised spending and could record contributions. The Internal Auditor may do none of
those things. Article 6.1(b)(d) says so expressly and says the separation may not be waived by the
Board. The meeting should understand that this is a deliberate removal of power from one officer, and
that only the Treasurer and the Deputy Treasurer can now record a contribution.

**5.3 The K1,000 two-signature threshold.** The old Constitution said K5,000; the platform enforces
K1,000. The draft follows the platform. If the meeting prefers K5,000, the platform's threshold has to
be raised to match — otherwise the by-laws permit something the software refuses.

**5.4 Locking a member out until the first contribution.** Article 2.3 gives a member no rights until
the first contribution is recorded. Section 25 of the Act supports it, and the platform already does
it, but the meeting should confirm it rather than discover it later.

**5.5 The reserve gates.** Now K50,000 for land and K40,000 for a business. As at 17 December 2026 the
Land and Capital Reserve held about **K12,780** and grows by roughly **K2,300 a month** at the current
collection rate, so the land gate is about **sixteen months away** rather than the five years the old
K150,000 figure implied. The Business Seed Fund held about **K4,260** and grows by roughly **K780 a
month**, so the K40,000 business gate is close to **four years away** — still a long way off. Note
that Article 9.2 measures uncommitted reserves after a six-month operating buffer, not the Business
Seed Fund alone, so the real figure is somewhat better than that.

**5.6 The acting-officer article.** Article 6.11 was added on 17 December 2026, after the Treasurer
and the Deputy Treasurer were both out of the country at the same time. The 2026 Constitution
provided only that the Deputy Treasurer steps into the Treasurer's role on absence, incapacity or
vacancy, so when the Deputy was away too there was nothing to fall back on, and the Board stood at
four directors present against a quorum of five. The meeting should confirm that an acting officer
holds the full office, including a Board vote and a place in the quorum, because without that the
Board cannot act at all while two directors are abroad. The same article requires a casual vacancy
to be filled by election at the next General Meeting, and forbids the Board from filling one by
appointment.

---

## 6. Settled, and the one blank left

| Article | Settled as |
| --- | --- |
| 2.1 | Serving and retired members of the **Zambia Defence Forces**, of any unit |
| 7.1, 7.9 | Meetings may be held **online, in person, or both**; a member participating online is present, counts towards quorum, and may vote |
| 7.3 | The Annual General Meeting is held in **March** |
| 1.7 | Area of operation is **the whole Republic of Zambia** |
| 2.7 | Entrance fee **nil**; annual membership fee **nil** |
| 8.3 | Land gate **K50,000** |
| 9.2 | Business gate **K40,000** |

| Article | Blank still open | Fill in with |
| --- | --- | --- |
| 4.5 | **[PERCENTAGE]** | the share of net surplus carried to the Reserve Fund — ask the District Co-operative Office, the Act does not prescribe one |

---

## 7. The risks

**The 70% retention.** Unchanged, and still the biggest open question. The Act does not let a
co-operative confiscate a member's stake: on withdrawal a member is paid their shares at par or
paid-up value and other interests at book value (s36), and on expulsion the member must be refunded
their share capital or other interest (s37(5)(b)). The 70% works only because Article 2.6 defines the
monthly contribution as pooled money that is **not** a member's interest. That is an honest
description of what BISWIC does, and it is what the 2026 Constitution already said in Article
10.4(b): "contributions are pooled and may already be committed".

The Registrar may take the view that accumulated contributions are "other interests of the member in
the co-operative society" and refuse. **Ask the District Co-operative Office before the Annual General
Meeting**, specifically about Article 2.6 and the retention in Articles 10.4 and 10.5. If they refuse,
a smaller retention plus the arrears, set-off and expulsion machinery will do most of the work.

**How the 70% is taken.** Article 10.4(b) pays 30% of the total contributions paid, then sets off
arrears, loans and guarantees against that 30%. If the member's debts exceed 30% the member receives
nothing and the balance stays owing under Article 10.5(i). That is the intended result, but the
meeting should know it before it votes.

**The by-laws now describe the platform.** That is the point of this draft, but it carries an
obligation: if the platform's rules change, the by-laws have to change with them. The threshold in
Article 6.5 and the allocation table in Article 4.1 are the two most likely to drift. Keep the
platform's configuration file and Article 4.1 side by side when either is edited.

---

## 8. What to do, in order

1. Fill the blanks in section 6.
2. Take the draft to the District Co-operative Office and ask about Article 2.6, the 70% retention,
   and the Reserve Fund percentage.
3. Put the six decisions in section 5 to the Board and settle a recommendation for each.
4. Give the 14 days' notice under Article 12.1(b), with the proposal signed by 10 members or by the
   Board.
5. Pass the resolution printed on the front page of the draft, and record it in Schedule C.
6. Sign four copies and file them with the application for registration — form GS1, K10, with the
   District recommendation letter and the minutes of the formation meeting. See
   docs/cooperative-registration-zambia.md.
7. Only then release the platform's founding lock — which Article 2.2 now lifts automatically on
   registration — and record the leaving month for the seven members who have never paid, so K3,500
   of phantom arrears stops appearing in every report.

---

*Prepared 17 December 2026. Sources: Co-operative Societies Act, No. 20 of 1998; Co-operative
Societies Regulations, 1999 (SI No. 26 of 1999); MSMED, Formation and Registration of Cooperatives
(October 2025). Working papers: docs/constitution-schedule-of-amendments.md and
docs/bylaws-consolidated-2026.md.*
