-- Answers: what does normal login behavior look like? (Data and scope: Baseline)
-- Overall size and success rate
SELECT COUNT(*)                                        AS logins,
       COUNT(DISTINCT user_id)                         AS users,
       ROUND(100.0 * SUM(login_successful = 'True') / COUNT(*), 1) AS pct_successful
FROM logins;

-- Share of logins by country
SELECT country,
       COUNT(*)                                        AS logins,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM logins), 1) AS pct_of_logins
FROM logins
GROUP BY country
ORDER BY logins DESC
LIMIT 10;
