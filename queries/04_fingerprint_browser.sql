-- Answers: is one exact browser build behind the takeovers? (Findings: fingerprint)
-- Most common exact browser versions among takeover logins
SELECT browser, COUNT(*) AS takeover_logins
FROM logins
WHERE is_account_takeover = 'True'
GROUP BY browser
ORDER BY takeover_logins DESC
LIMIT 10;

-- How rare the fingerprint is overall, how many victims had it on a takeover login,
-- and how many real users (never taken over) also use it
SELECT ROUND(100.0 * SUM(browser = 'Chrome 79.0.3945.192.218') / COUNT(*), 2) AS pct_of_all_logins,
       (SELECT COUNT(DISTINCT user_id) FROM logins
        WHERE is_account_takeover = 'True'
          AND browser = 'Chrome 79.0.3945.192.218') AS victims_with_fingerprint,
       (SELECT COUNT(DISTINCT user_id) FROM logins WHERE is_account_takeover = 'True') AS victims,
       (SELECT COUNT(DISTINCT user_id) FROM logins
        WHERE browser = 'Chrome 79.0.3945.192.218'
          AND user_id NOT IN (SELECT user_id FROM logins WHERE is_account_takeover = 'True')) AS real_users_with_fingerprint
FROM logins;
