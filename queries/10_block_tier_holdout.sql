-- Answers: how does the block tier perform on the holdout set? (Detection rule: results table)
SELECT t.is_account_takeover, COUNT(*) AS logins_flagged
FROM logins t
WHERE t.login_time >= '2020-07-01' AND t.login_time < '2020-12-01'
  AND ((t.browser = 'Chrome 79.0.3945.192.218'
        AND NOT EXISTS (SELECT 1 FROM logins o
                        WHERE o.user_id = t.user_id
                          AND o.browser = t.browser
                          AND o.login_time < t.login_time))
       OR t.ip LIKE '91.240.236.%')
GROUP BY t.is_account_takeover;

-- Denominators: all holdout logins by label
SELECT is_account_takeover, COUNT(*) AS logins
FROM logins
WHERE login_time >= '2020-07-01' AND login_time < '2020-12-01'
GROUP BY is_account_takeover;
