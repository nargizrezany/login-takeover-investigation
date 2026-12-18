-- Answers: did attackers hide on busy shared networks? (Findings: dedicated infrastructure)
-- Distinct users per takeover IP, busiest first
SELECT ip, COUNT(DISTINCT user_id) AS users
FROM logins
WHERE ip IN (SELECT ip FROM logins WHERE is_account_takeover = 'True')
GROUP BY ip
ORDER BY users DESC
LIMIT 10;

-- For comparison: the busiest flagged attack IPs, which real users share
SELECT ip, COUNT(DISTINCT user_id) AS users
FROM logins
WHERE is_attack_ip = 'True'
GROUP BY ip
ORDER BY users DESC
LIMIT 10;
