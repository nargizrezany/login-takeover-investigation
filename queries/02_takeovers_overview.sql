-- Answers: how many takeovers are there, on how many accounts, and when? (Data and scope)
SELECT COUNT(*)                AS takeover_logins,
       COUNT(DISTINCT user_id) AS accounts
FROM logins
WHERE is_account_takeover = 'True';

-- Takeovers per month ("always on")
SELECT strftime('%Y-%m', login_time) AS month,
       COUNT(*)                      AS takeover_logins
FROM logins
WHERE is_account_takeover = 'True'
GROUP BY month
ORDER BY month;
