-- Answers: can known attack IPs be made precise enough to use? (Detection rule: fairness)
-- Known attack IPs alone
SELECT is_account_takeover, COUNT(*) AS logins
FROM logins
WHERE is_attack_ip = 'True'
GROUP BY is_account_takeover;

-- Known attack IPs AND the country seen most in takeovers (never used alone)
SELECT is_account_takeover, COUNT(*) AS logins
FROM logins
WHERE is_attack_ip = 'True' AND country = 'RO'
GROUP BY is_account_takeover;
