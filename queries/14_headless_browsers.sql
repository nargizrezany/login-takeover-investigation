-- Answers: did attackers use obvious automation such as headless browsers? (Findings: no obvious automation)
SELECT is_account_takeover, COUNT(*) AS logins
FROM logins
WHERE browser LIKE '%headless%'
GROUP BY is_account_takeover;
