-- Answers: how does the challenge tier perform on the holdout set? (Detection rule: results table)
WITH attacker_networks AS (
  SELECT asn FROM logins
  WHERE login_time < '2020-07-01'
  GROUP BY asn
  HAVING SUM(is_account_takeover = 'True') >= 2 AND COUNT(*) < 1000
)
SELECT t.is_account_takeover, COUNT(*) AS logins_flagged
FROM logins t
WHERE t.login_time >= '2020-07-01' AND t.login_time < '2020-12-01'
  AND ((t.browser = 'Chrome 79.0.3945.192.218'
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
       OR t.asn IN (SELECT asn FROM attacker_networks))
GROUP BY t.is_account_takeover;
