# Account Takeover Investigation: Case Report

By Nargiz Huss · December 2026

## Summary

This project investigates account takeovers: logins where someone other than the owner gets into an account. It was inspired by Anthropic's September 2026 threat intelligence report, which describes real operations that took over accounts with stolen credentials and their own tools. As a QA analyst, I wanted to know whether those attacker behaviors show up in login data, and whether they can be caught without locking out real users.

I turned the attacker behaviors described in the report's real cases into hypotheses and tested them against 857,940 logins from a public, synthesized dataset. The investigation, the rule and the conclusions are my own.

**Tools:** SQL in SQLite (DB Browser and the command line) for the investigation, Python to connect to the database and calculate facts, and the Claude API to draft case summaries.

**How AI and Python work together:** for each flagged account, a Python script pulls the full login history from the database and calculates the exact facts: counts, repeated IPs, browsers, and matches to known attacker traces. It sends them to Claude with strict rules: cite a row for every claim, and separate facts from interpretations. Claude drafts the case summary, and I verify every claim against the data.

**Python does the counting → the AI interprets and writes a first draft of the case → the analyst verifies and makes the final decision.**

**What the attackers looked like:** they rarely guessed passwords. They logged in with credentials that already worked, from small dedicated networks, using one reused browser build.

**The rule I built:** two tiers, because blocking and challenging carry different costs for a real user. The **block tier** flags a login when the attackers' exact browser build appears on an account that has never used it, or when the login comes from a known attacker IP block. The **challenge tier** adds weaker signals: impossible travel, known attack IPs from an unusual country, and small networks the attackers kept reusing.

**Results:** tested on eight months of data it had never seen (July 2020 to February 2021), the block tier caught about half of all takeovers while flagging about 1 in 8,000 legitimate logins, precise enough to support blocking, after a shadow-mode launch confirms it on live traffic. The challenge tier caught 86% while flagging about 1 in 300, and asks for a verification code instead of blocking.

**Strengths of the rule:**

- High precision where it blocks, so real users are rarely locked out.
- Explainable: every flag has a clear reason, which supports appeals and audits.
- Fairly tested on months it had never seen, with a check that no test data leaked in.
- Fast to run: each check is a simple lookup.

**Weaknesses of the rule:**

- Its specific values age: the browser fingerprint fell from about 3 in 4 takeovers to about half within months, so the lists need regular refreshing.
- It misses quiet takeovers with no distinctive trace, about 1 in 7.
- "New for this account" cannot judge an account's very first login.
- It was built on synthesized data with incomplete labels, so the exact values would need retuning on real data.

**Recommendation:** launch both tiers in shadow mode with weekly monitoring, then move to blocking once the results match expectations.

## Data and scope

The investigation used 857,940 logins with labeled takeovers, which made every signal measurable on both sides: the attacks it catches and the real users it affects.

The data comes from the public [Login Data Set for Risk-Based Authentication](https://zenodo.org/record/6782156) (CC BY 4.0). It was synthesized from the login behavior of a large online service with millions of users, so it reflects realistic patterns without containing any real person's data. I worked with a sample of 857,940 logins from the full dataset of over 33 million, a size that kept queries fast enough to test and refine each hypothesis quickly.

I chose a public, synthesized dataset on purpose: anyone can reproduce my results, and no real user's data was ever exposed. That's the same privacy standard I'd hold in a real Trust & Safety team.

| Item | Value |
| --- | --- |
| Logins | 857,940 (sample of over 33 million) |
| Users | 215,126 |
| Period | Feb 3, 2020 to Feb 28, 2021 |
| Takeover logins (ground truth) | 141, on 138 accounts (0.02% of logins) |
| Fields used | login time, user, IP address, country, network (ASN: the provider that owns a block of IP addresses), browser and version, operating system, device type, login success, and two labels: attack IP and account takeover |

**Scope:** account takeovers visible at login. Out of scope: what attackers did after login, payment fraud, and real-time performance.

**A realistic imbalance:** takeovers are only 0.02% of logins, the same needle-in-a-haystack imbalance real teams face, which is why every false positive matters.

**Baseline: what normal looks like.** No signal means anything until you know what normal looks like. In this data, 73% of logins succeed, 62% come from Norway and 24% from the US, and 67% are on mobile. Every finding below is measured against this baseline. Takeovers ran steadily from February to November 2020, 10 to 17 in most months, so detection has to be always on.

**Ground truth, with one caveat.** The takeover labels are treated as ground truth: the correct answers used to measure every signal. Without ground truth, you can't measure a rule; you can only guess. Labeled takeovers were a requirement for this project, not a convenience. Some attacker logins appear to be unlabeled, so recall and false-positive figures are estimates (see Limits).

## Method

Every signal was treated as a hypothesis, tested against the data, and kept only if it caught takeovers at an acceptable cost to real users.

1. **Learn normal first.** Measure how legitimate users log in before judging any login as unusual.
2. **Take hypotheses from published threat intelligence.** Anthropic's September 2026 threat report describes real operations, mainly GTG-50014 (replayed credentials from reused infrastructure) and GTG-20006 (attacker-owned tooling and stolen sessions). Each described behavior became a question for the data. A hypothesis that fails is a finding too: knowing what attackers did not do keeps the rule from chasing the wrong signals.
3. **Measure both sides.** For every signal: recall (the share of takeover logins it flags), false positives (legitimate logins it flags), and precision (of the logins a signal flags, how many are real takeovers). A signal that looks strong on takeovers can still flag half of all real users. A signal is only as good as its cost. I also checked whether false positives fall unfairly on one group, such as users from one country.
4. **Compare the attacker to the victim.** Per-user signals ("a browser this account has never used") beat population-wide ones, because victims are not average users.
5. **Test fairly.** Build on February to June 2020, score on a holdout set, July 2020 to February 2021, and check for data leakage: information from the test months sneaking into how the rule was built.
6. **Study the misses.** Every takeover the rule missed was reviewed for a pattern. That's how the attack-IP-plus-country signal was found.
7. **Match the action to the confidence.** High-precision signals justify a block; weaker signals justify a verification step. The stronger the evidence, the stronger the action.
8. **Keep a human in the loop.** Every AI-written case summary was checked claim by claim against the data before any conclusion was drawn.

Every number in this report comes from a SQL query in the project repository (the key ones are in the appendix), so the results can be reproduced.

## Findings: who the attackers were

The attackers didn't break in; they logged in. They used credentials that already worked, came from small networks of their own, reused one browser build, and targeted only a few accounts at a time, so they never generated enough activity to trigger a volume-based alert.

I built this investigation case by case from Anthropic's September 2026 threat report, which documents real threat operations. For each case, I turned the behavior it describes into a question and tested it against the data. Every finding below is paired with the matching case; codes like GTG-50014 are Anthropic's names for the threat actors it describes.

| Finding | Evidence | Matching case in Anthropic's report | What it means for detection |
| --- | --- | --- | --- |
| Attackers used working credentials; they did not guess | 49% of victims never had a failed login; only 9% of takeovers had a failure in the hour before | GTG-50014: stolen credentials replayed | A "failures, then success" rule would miss over 90% of takeovers |
| One reused browser build acted as a fingerprint | Chrome 79.0.3945.192.218 was 0.06% of all logins but present for 64% of victims | GTG-20006: attacker-owned tooling | Strong signal, but 82 real users also use it, so combine it with "new for this account" |
| Dedicated, not shared, infrastructure | The busiest takeover IP had about 10 users; real shared networks had about 70. Every account seen on 91.240.236.x was a victim; 10 small networks held 62% of takeovers | GTG-50014: reused infrastructure | Blocking these networks costs almost no real users |
| Low and slow | About 2 in 3 attacker IPs were used once; about 1 in 3 were reused for months, roughly one account at a time, with near-perfect success | GTG-50014: harvested credentials used carefully | Volume alerts miss them; one-time IPs need per-user signals |
| Concentrated geography | Romania had 0.2% of all logins but 56% of takeover logins | GTG-50014: geofenced operations | Useful only in combination with attack IPs, never alone |
| The attacker is often the first one seen | 34% of takeover logins were the account's first login in the data; most used the fingerprint browser | Fraud account factory case, as a contrast: these were existing accounts taken over, not new accounts created by attackers | "New for this account" cannot judge a first login; other signals must |
| They come back | One account was taken over again 45 days later from different infrastructure | GTG-50014: access is resold | Recovery must close every door, not just reset the password |
| No obvious automation | Only 2 headless-browser logins in the whole dataset, both the owner's own script | GTG-20006: attacker-owned tooling (here, no headless automation was found) | Headless alone is a weak signal |

**The finding that shaped everything else:** the attackers didn't guess passwords; most got in on the first try with credentials that already worked. That's why the rule looks at who is logging in and from where, rather than counting failed attempts, and why a classic "failures, then success" rule would have missed most of these takeovers.

**Patterns from the report that did not appear in this dataset.** These results describe this synthesized dataset only. They don't suggest the report's cases are wrong; they show which tactics this particular group of attackers did and didn't use. Different threat actors use different tactics, and knowing which ones are absent helps a team focus its detection effort.

- **Hiding on shared networks** (GTG-20006 hid on hotel Wi-Fi). Takeover IPs had at most about 10 users, while real shared networks had about 70. These attackers used dedicated infrastructure instead of blending into crowds. For detection, it means their networks can be blocked with very few false positives.
- **Account factories** (the fraud account factory case: attackers creating many new accounts). The IPs with the most new accounts were busy shared networks with no takeovers. The one suspicious burst, 26 accounts tried in 3 hours on Christmas Eve 2020, turned out to be failed credential stuffing. Here, attackers took over existing accounts instead of creating new ones, but a burst alert still has value as an early warning.
- **Password guessing as the way in.** The loudest attack, 189 attempts on one account from rotating IPs, never succeeded, and only about 1 in 10 takeovers had a failed login just before. Loud attacks failed; quiet ones worked. A rule built on failed logins would have watched the wrong attackers.

## The detection rule

The rule I built has two tiers, an approach called graduated enforcement: the stronger the evidence, the stronger the action, because blocking and challenging carry different costs for a real user. On eight months of data it had never seen, the block tier caught about half of all takeovers while flagging about 1 in 8,000 legitimate logins; the challenge tier caught 86% while flagging about 1 in 300. That holdout set ran from July 2020 to February 2021, with 65 takeover logins and 525,572 legitimate logins; all of its takeovers fall in July to November 2020, when the labels end.

**How the rule was built.** Every signal was written as a SQL query in SQLite and scored the same way: takeovers caught against legitimate logins flagged.

1. **Find candidate signals** in the investigation: the fingerprint browser (one exact browser build the attackers reused), attacker IP blocks, impossible travel, attack IPs by country, and small attacker networks.
2. **Measure each signal on its own,** grouping results by the takeover label (`GROUP BY is_account_takeover`) to see recall and false positives side by side.
3. **Make signals personal to each user.** "New for this account" uses `NOT EXISTS` to check whether the same user had used the same browser before.
4. **Add time windows.** Impossible travel compares each login with the same user's logins in the previous 2 hours, using `julianday` to measure the gap.
5. **Combine signals:** require two signals together for a precise core, and accept either one only for additions that flag few real users.
6. **Assign each combination to a tier** by its precision: block where almost certain, challenge where not.
7. **Score the final rule on the holdout set,** after building it on the first five months only.

| Tier | Flags a login when | Takeovers caught (recall) | Legitimate logins flagged | Action |
| --- | --- | --- | --- | --- |
| Block | The fingerprint browser appears on an account that has never used it, or the login comes from a known attacker IP block (91.240.236.x) | 31 of 65 (48%) | 64 (0.012%, about 1 in 8,000) | Block, after a shadow-mode launch, with a fast recovery and appeal path |
| Challenge | Anything in the block tier, or impossible travel (a different country within 2 hours), or a known attack IP from Romania, or a network on the attacker-network list | 56 of 65 (86%) | 1,723 (0.33%, about 1 in 300) | Ask for a verification code |

### Design choices

**Why the rule starts strict.** Requiring two signals together makes a rule precise; accepting either one catches more takeovers but also inherits the false positives of the noisier signal. Requiring the fingerprint browser **and** that the account had never used it caught 79 takeovers while flagging only 94 legitimate logins. Accepting the fingerprint **or** a known attack IP caught 111, but flagged about 73,000. So the rule starts with a precise core and adds only signals that flag few real users.

**Why impossible travel only challenges.** It caught 11% of takeovers for 0.19% of legitimate logins: cheap but narrow. VPNs and one phone switching networks can look like travel, so a real user should be able to verify and continue.

**Fairness: location is never used alone.** Romania appears in the rule only together with a known attack IP, and only in the challenge tier, so a real user just verifies and continues. A country on its own would unfairly flag legitimate users.

### Testing

**Fair test.** The whole rule was built on February to June 2020 and scored on the holdout set, July 2020 to February 2021; all of its takeovers fall in July to November, when the labels end. The attacker-network list was built from the build months only (networks with at least 2 takeovers and fewer than 1,000 logins); on the holdout set, it caught 58% of takeovers on its own.

**Data-leakage check.** I first found the fingerprint and the 91.240.236.x block while exploring all the data. Both were already clear in the build months: the fingerprint appeared in 56 of 76 takeovers there against only 215 legitimate logins, and the block in 9 takeovers. So the test holds.

**Concept drift: the fingerprint is aging.** Its share of takeovers fell from about 3 in 4 (February to June) to about half (July to November). Attackers update their tools, so the lists need a regular refresh, and per-user signals carry more weight over time.

**What the rule misses.** About 1 in 7 takeovers had no distinctive trace: a common browser, a one-time IP and the expected country. With login data alone, they look like the real owner. Catching them needs signals from after login, which is the "Later" recommendation.

### Impact on real users

**False positives on the block tier.** Of the logins the block tier flags, about 1 in 3 is a labeled takeover, compared with about 1 in 8,000 among all logins. Many of the rest sat on accounts that had already been taken over, so some are likely attacker logins that were never labeled. Never block without a way back: every blocked user gets a fast recovery path and a way to appeal.

## AI-assisted case review

**The structure in one line: Python does the counting → the AI interprets and writes a first draft of each case → the analyst verifies and makes the final decision.**

Reviewing a flagged account means reading its whole login history, which is slow. I used AI to speed up that review, and I measured whether it could be trusted. Claude drafted useful case summaries, but every error came where the model counted, listed or labeled things itself; facts calculated in code were always correct.

**How the pipeline works:**

1. A Python script reads every login for one flagged account from the SQLite database, using Python's built-in `sqlite3` library.
2. Python calculates the facts: failed logins, takeover labels, repeated IPs, browsers with first and last dates, and rows that match known attacker fingerprints, attacker networks or shared networks.
3. The script sends the numbered rows, the facts and the team's known context to Claude (a Sonnet model) through the Claude API, using the Anthropic Python SDK, with rules: cite a row for every claim, label each claim Fact or Interpretation, and list uncertain logins separately.
4. Claude writes a structured case summary; the script saves it.
5. I check every claim against the raw rows and record it in a check table.

**Measured accuracy:**

- **Version 1:** Claude read the raw rows and counted by itself.
- **Version 2:** Python calculated the facts and added the team's known context; Claude only interpreted.
- **Scoring:** each claim was marked correct, wrong, or partly right against the raw rows.

| Run | Account | Correct claims | Main errors |
| --- | --- | --- | --- |
| Version 1 | Taken over twice | 9 of 12 | Missed a repeated IP; treated a shared network as the attacker |
| Version 2 | Same account | 11 of 12 | Both earlier errors fixed |
| Version 2 | Real takeover | 6 of 12 | Miscounted countries; labeled an assumption as a fact |
| Version 2 | False alarm | 9 of 11 | Same assumption-as-fact mislabel; missed evidence pointing to the owner |

Across all runs, the pattern was the same: facts calculated by Python were always correct, and the errors appeared where the model counted, listed or labeled things on its own. On the false alarm, it correctly declined to call a takeover.

**Lessons for working with AI in enforcement:**

- Give the model the team's context; it can only use what it is told.
- Let code do the counting, let the AI interpret, and always verify.
- Require a row citation for every claim, so checking is fast and guesses stand out.
- Separate facts from interpretations, and allow "uncertain."
- Measure, improve one thing at a time, and measure again.
- The AI drafts and the analyst decides: enforcement affects real people and must be explainable on appeal.

**The principle behind the pipeline: code owns the facts, the AI owns the first draft, and the analyst owns the decision.**

**Readiness:** useful today as a drafting aid with analyst review; not ready to support enforcement on its own. Before wider use, its accuracy should be confirmed on a larger sample.

**Secrets management:** the API key was stored as an environment variable on a personal computer, never written into code or shared files.

**Data handling:** this project used synthesized data only. In production, the model would receive only the fields a case needs, under the company's data and privacy policies.

## Business impact

For a Safeguards team, the rule's value comes down to three questions: how much harm it prevents, what it costs legitimate users, and how much analyst work it creates. On all three, the two tiers keep the cost small: at an illustrative volume of 1 million logins a day, the rule would block about 120 and ask about 3,300 to verify, while putting 86% of takeovers in front of a block or a verification step. Security and user experience don't have to be a trade-off; the two tiers are how this rule avoids choosing between them.

| Lens | What the rule delivers | What to monitor |
| --- | --- | --- |
| User harm prevented | 86% of takeovers face a block or a verification step before the attacker gets in; this protects users from stolen personal data, fraud losses from unauthorized purchases, changed recovery details and resale of their account | Recall on confirmed takeovers, week by week |
| Legitimate users | About 1 in 300 is asked to verify and continues; about 1 in 8,000 is blocked, always with a fast recovery and appeal path | Challenge pass rate, appeal overturn rate, false positives by country |
| Analyst workload | Challenges resolve themselves: the user verifies, with no analyst needed. Only blocks and appeals reach a person, and AI-drafted case summaries cut the time per case | Queue size and time per case |
| Business cost | Fewer fraud losses, chargebacks and account recovery costs, and less loss of customer trust; the cost is a small amount of friction | Support tickets, abandoned logins and churn |

**Why the block tier is kept narrow.** False positives have a real cost: support tickets, abandoned logins and churn, meaning customers who leave. From testing payment and identity flows, I know how a single unnecessary verification step can cause a customer to abandon a purchase. A hard block is far more serious, so it is reserved for the highest-precision signals.

**What a decision-maker would need next.** The dataset contains no transaction or revenue data, so losses cannot be measured directly here. With real data, I would build an expected-cost model: attach a cost to each side, the average loss per missed takeover against the support and churn cost per false positive, and set each tier's threshold where the total cost is lowest. That turns the launch decision from a judgment call into a measured trade-off.

## Recommendations

Launch both tiers now, starting in shadow mode, with weekly monitoring, then extend and deepen the defenses as capacity allows. Recommendations are ordered by how directly they reduce harm and how much new work they need. Owners are general roles, not specific teams.

| Priority | Recommendation | Owner | Success measure |
| --- | --- | --- | --- |
| Now | Launch both tiers in shadow mode first (flagging without acting), then turn on blocking once the results match expectations, with recovery and appeal paths for blocked users | Safeguards, with identity engineering | Recall on confirmed takeovers; appeal overturn rate |
| Now | Monitor the rule weekly, including a fairness check of false positives by country | Safeguards | Drift detected early; no group affected unfairly |
| Next | Refresh the fingerprint and attacker-network lists on a fixed schedule | Safeguards | Recall stays stable month to month |
| Next | Add an early-warning alert for credential stuffing (bursts of failed logins across many accounts) | Safeguards | Bursts caught before any successful takeover |
| Next | Run full recovery after every takeover: reset the password, end all sessions, check recovery details, add a second factor | Trust & Safety operations | Fewer repeat takeovers on the same account |
| Later | Monitor risky actions after login, such as changing the email, password or payment method | Identity engineering, with Safeguards | Takeovers missed at login are caught afterwards |
| Later | Use AI case summaries as drafts, with an analyst deciding every action and a weekly accuracy check | Safeguards | Faster case review with a stable error rate |

**Decision requested:** approve a shadow-mode launch of both tiers with weekly monitoring, moving to blocking once the results match expectations; the other recommendations follow as capacity allows.

## Limits

The method carries over to real work; the exact values do not. Each limit below is paired with what it means for a launch decision and how to address it.

| Limit | What it means for the decision | How to address it |
| --- | --- | --- |
| Synthesized data | The method is proven; the exact values, such as the browser build and the IP block, would not transfer to another platform | Rebuild the lists on the platform's own data before launch |
| Incomplete labels | "Legitimate" means "not labeled as a takeover," so recall and false-positive figures are estimates, not exact | Have analysts confirm a sample of flagged cases |
| Offline testing only | The rule was tested on historical data, not live traffic, so its real-time performance is unknown | Run it in shadow mode first: it flags logins without taking action, so its decisions can be compared with reality before blocks are turned on |
| Login events only | The data shows nothing after login, so it cannot show what attackers did or how credentials were stolen | Add post-login monitoring (the "Later" recommendation) |
| Small AI sample | AI case summaries were checked on three accounts with one model; accuracy is promising but not yet proven at scale | Check a larger sample before relying on the summaries |
| No cost data | Business impact is framed as trade-offs, not a dollar figure | Build the expected-cost model with real data |

**Overall confidence:** high in the method and moderate in the exact numbers, which is why the first recommendation is a monitored launch, not a permanent rule.

## Appendix: key queries and repository

**How to reproduce.** Download the [Login Data Set for Risk-Based Authentication](https://zenodo.org/record/6782156) from Zenodo, load it into SQLite, and run the queries in the repository's `queries/` folder. The data file is not in the repository because of its size, and no API key is in the repository: the Python script reads it from an environment variable.

**The challenge tier.** Answers: which logins should be challenged, and which blocked? The block tier is its first two conditions, and the attacker-network list is built from February to June only. Result: 86% of takeovers caught, about 1 in 300 legitimate logins flagged (see The detection rule).

```sql
SELECT *
FROM logins t
WHERE (t.browser = 'Chrome 79.0.3945.192.218'
       AND NOT EXISTS (SELECT 1 FROM logins o
                       WHERE o.user_id = t.user_id
                         AND o.browser = t.browser
                         AND o.login_time < t.login_time))
   OR t.ip LIKE '91.240.236.%'
   OR EXISTS (SELECT 1 FROM logins o
              WHERE o.user_id = t.user_id
                AND o.country <> t.country
                AND o.login_time < t.login_time
                AND julianday(t.login_time) - julianday(o.login_time) <= 2.0/24)
   OR (t.is_attack_ip = 'True' AND t.country = 'RO')
   OR t.asn IN (SELECT asn FROM logins
                WHERE login_time < '2020-07-01'
                GROUP BY asn
                HAVING SUM(is_account_takeover = 'True') >= 2
                   AND COUNT(*) < 1000);
```

**Data-leakage check.** Answers: could the fingerprint and the IP block have been found from the first five months alone? Result: yes, so the fair test holds (see The detection rule, Testing).

```sql
SELECT CASE WHEN login_time < '2020-07-01'
            THEN '1) Feb-Jun (build)' ELSE '2) Jul-Nov (test)' END AS period,
       SUM(is_account_takeover = 'True') AS takeovers,
       SUM(is_account_takeover = 'True'
           AND browser = 'Chrome 79.0.3945.192.218') AS takeovers_with_fingerprint,
       SUM(is_account_takeover = 'True'
           AND ip LIKE '91.240.236.%') AS takeovers_from_ip_block,
       SUM(is_account_takeover = 'False'
           AND browser = 'Chrome 79.0.3945.192.218') AS legitimate_with_fingerprint
FROM logins
WHERE login_time < '2020-12-01'
GROUP BY period
ORDER BY period;
```

**How long attacker IPs stay active.** Answers: are attacker IPs reused or thrown away? Result: about 2 in 3 were used once, and about 1 in 3 were reused for months (see Findings).

```sql
SELECT CASE WHEN d < 1 THEN 'a) under 1 day'
            WHEN d < 30 THEN 'b) 1-30 days'
            WHEN d < 180 THEN 'c) 1-6 months'
            ELSE 'd) over 6 months' END AS active_for,
       COUNT(*) AS takeover_ips
FROM (SELECT ip, julianday(MAX(login_time)) - julianday(MIN(login_time)) AS d
      FROM logins
      WHERE ip IN (SELECT ip FROM logins WHERE is_account_takeover = 'True')
      GROUP BY ip)
GROUP BY active_for
ORDER BY active_for;
```

**Repository contents:**

| File | What it holds |
| --- | --- |
| README.md | This case report |
| queries/ | The SQL behind every number in the report, one file per finding |
| case\_summary\_v2.py | The AI case-summary script; reads the API key from an environment variable |
| check\_tables.md | Every AI claim checked against the data |
| requirements.txt | The Python package the script uses (anthropic) |

**Glossary:**

| Term | Meaning |
| --- | --- |
| ASN | The network provider that owns a block of IP addresses |
| Concept drift | Attacker behavior changing over time, so a rule slowly weakens |
| Credential stuffing | Trying stolen usernames and passwords on many accounts at once |
| Data leakage | Information from the test data sneaking into how a rule was built |
| Expected-cost model | Comparing the cost of missed attacks with the cost of false positives to choose a threshold |
| False positive | A legitimate user flagged by mistake |
| Graduated enforcement | Matching the strength of the action to the strength of the evidence |
| Ground truth | The labels treated as the correct answers |
| Holdout set | Data kept aside and used only for testing |
| Human in the loop | A person reviews before any enforcement action is taken |
| Precision | Of the logins a rule flags, the share that are real attacks |
| Recall | Of all real attacks, the share a rule catches |
| Shadow mode | Running a rule that flags but takes no action, to check it before launch |

**Sources:** [Login Data Set for Risk-Based Authentication](https://zenodo.org/record/6782156) (Zenodo, CC BY 4.0); Anthropic, [Detecting and countering misuse of AI: September 2026](https://www.anthropic.com/threat-intelligence-report-september-2026).
