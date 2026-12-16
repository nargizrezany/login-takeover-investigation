# Check tables: AI case summaries verified against the data

Every claim in each Claude case summary was checked against the raw login rows and marked correct, wrong, or partly right.

- **Version 1:** Claude read the raw rows and counted by itself.
- **Version 2:** Python calculated the facts and added the team's known context; Claude only interpreted, citing a row for every claim and labeling each claim Fact or Interpretation.

## Account 2719016584798672911 (taken over twice)

| Version | Claude's claim | Result | Note |
| --- | --- | --- | --- |
| 1 | Before Aug 2020, successful logins only from Norway on mobile (Android 2.3.4); the only earlier failure was Apr 14 | Correct | Checked rows Apr–Jul |
| 1 | Takeover started Aug 18, 05:05, desktop Chrome from Indonesia; a second desktop login from Denmark at 08:30 | Correct | Matches the first two Chrome rows |
| 1 | 42 successful logins flagged attack IP, Aug 20 – Jan 3 | Correct | Counted one by one: 42 |
| 1 | A second takeover label on Oct 2 (Romania, Chrome Mobile 81) | Correct | Matches the row |
| 1 | 33 of the 42 flagged logins are from Romania | Correct | The other 9: NL, ID, CA (2), CZ, NO (4) |
| 1 | Owner and attacker used the account in parallel for about 4.5 months | Correct | Norwegian Android logins continue between attacker logins |
| 1 | The attacker's browser changed from Chrome …192.218 to …192.205 from Sep 24 | Correct | Matches the finding that the fingerprint weakened as attackers changed tools |
| 1 | The only repeated attacker IP is 5.180.170.65 | Incomplete | 10.0.11.199 also appears twice |
| 1 | The 4 December logins from Norway (10.0.11.x, Chrome 87) are attacker logins | Missing context | 10.0.11.x is a busy shared network, and Chrome 87 is a browser the attacker never used; not proven either way |
| 1 | 11 unflagged desktop Chrome 79 logins look like attacker activity | Correct | Counted: 11; shows the labels miss attacker logins |
| 1 | Private 10.x addresses make the country tag unreliable | Can't verify | True for real networks; not checkable in synthesized data |
| 1 | Recommended: treat as compromised, end sessions, reset credentials, add MFA, check recovery details, contact the owner | Correct | Matches standard recovery steps |
| 2 | Repeated IPs: 5.180.170.65, 37.191.195.39, 10.0.11.199, 10.0.59.220 | Correct (fixed) | Calculated by Python; version 1 missed 10.0.11.199 |
| 2 | December logins from 10.0.11.x (Chrome 87) can't be assigned to owner or attacker | Correct (fixed) | The known-context note about shared networks fixed version 1's mistake |
| 2 | IP 5.180.170.65 was used with both attacker browsers, linking mobile and desktop logins to one attacker | Correct (new) | New evidence neither version 1 nor I had spelled out |
| 2 | Highest-confidence attacker rows all have a known fingerprint or a known network | Inconsistent | One row has neither; probably the attacker, but it breaks Claude's own rule |

## Account 455892862430677747 (real takeover, caught by the block tier)

| Claude's claim | Result | Note |
| --- | --- | --- |
| Owner pattern rows 1–10: Norwegian IPs, Chrome 72, desktop | Correct | Matches the data |
| Switch on Jul 6 to the fingerprint browser from Romania; row 11 labeled takeover | Correct | Matches |
| No Norwegian IP or Chrome 72 after Jun 17 | Correct | Matches |
| No failed logins, no attack IPs, no known attacker networks | Correct | Matches the Python facts |
| All attacker rows are desktop | Correct | Device column confirms |
| Same IP used twice, 64 seconds apart (rows 15–16) | Correct | Timestamps confirm |
| Countries for rows 11–18: "RO, IT, DK, RO, RO, CA, DK" | Wrong | Lists 7 countries for 8 rows; one RO missing |
| "Five countries (RO, IT, DK, CA)" | Wrong | Only four countries; its own list shows four |
| "The takeover label is known to be incomplete" marked (Fact) | Wrong | A suspicion, not proven by the data; should be (Interpretation) |
| Row 11 is "a new browser family version" | Partly right | Same family (Chrome); only the version is new |
| The two DK addresses: "the data does not confirm" the same provider | Partly right | Too cautious: both rows have the same network (ASN) and city |
| Rows 9–10: only the browser version changed | Partly right | Missed that the operating system also changed |

## Account 8734871856565338780 (false alarm, flagged by impossible travel)

| Claude's claim | Result | Note |
| --- | --- | --- |
| 7 logins, Jul 2 to Aug 26 | Correct | Matches |
| Six successful logins within about 45 minutes on Jul 2 | Correct | Timestamps confirm |
| Logins alternate Finland → Canada → Finland | Correct | Matches |
| Same browser string on a mobile device in both countries | Correct | Same phone and operating system too |
| Switches took about 7 and about 6 minutes | Correct | Timestamps confirm |
| After a long gap, one failed login from a new IP in Finland on Firefox | Correct | Matches |
| No known attacker fingerprint, network or shared network | Correct | Matches the Python facts |
| 10.4.0.1 is a private-range address | Correct | Correct |
| "The labels are known to be incomplete" marked (Fact) | Wrong | Same mislabel as the previous account |
| Row 7: "a new IP and a different browser" | Partly right | Missed that row 7 is on the owner's own network (same ASN) and the same phone OS, which points to the owner |
| "Not a confirmed takeover; I would not lock the account" | Correct | The right judgment for a false alarm |

## Pattern across all checks

Facts calculated by Python were always correct. Errors appeared where the model counted, listed or labeled things on its own. On the false alarm, the model correctly declined to call a takeover.
