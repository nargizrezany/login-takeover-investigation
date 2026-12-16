-- Answers: is one exact browser build behind the takeovers? (Findings: fingerprint)
-- Most common exact browser versions among takeover logins
SELECT browser, COUNT(*) AS takeover_logins
FROM logins
WHERE is_account_takeover = 'True'
GROUP BY browser
ORDER BY takeover_logins DESC
LIMIT 10;

-- How rare the fingerprint is overall, and how many victims it touches
SELECT ROUND(100.0 * SUM(browser = 'Chrome 79.0.3945.192.218') / COUNT(*), 2) AS pct_of_all_logins,
       (SELECT COUNT(DISTINCT user_id) FROM logins
        WHERE browser = 'Chrome 79.0.3945.192.218'
          AND user_id IN (SELECT user_id FROM logins WHERE is_account_takeover = 'True')) AS victims_with_fingerprint,
       (SELECT COUNT(DISTINCT user_id) FROM logins WHERE is_account_takeover = 'True') AS victims
FROM logins;
