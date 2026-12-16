-- Answers: are attacker IPs reused or thrown away? (Findings: low and slow)
SELECT CASE WHEN d < 1   THEN 'a) under 1 day'
            WHEN d < 30  THEN 'b) 1-30 days'
            WHEN d < 180 THEN 'c) 1-6 months'
            ELSE              'd) over 6 months' END AS active_for,
       COUNT(*) AS takeover_ips
FROM (SELECT ip, julianday(MAX(login_time)) - julianday(MIN(login_time)) AS d
      FROM logins
      WHERE ip IN (SELECT ip FROM logins WHERE is_account_takeover = 'True')
      GROUP BY ip)
GROUP BY active_for
ORDER BY active_for;
