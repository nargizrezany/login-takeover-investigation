-- Answers: does a list of small attacker networks, built on the build months only, work on the holdout set?
-- (Detection rule: fair test)
WITH attacker_networks AS (
  SELECT asn
  FROM logins
  WHERE login_time < '2020-07-01'
  GROUP BY asn
  HAVING SUM(is_account_takeover = 'True') >= 2
     AND COUNT(*) < 1000
)
SELECT is_account_takeover, COUNT(*) AS logins
FROM logins
WHERE login_time >= '2020-07-01' AND login_time < '2020-12-01'
  AND asn IN (SELECT asn FROM attacker_networks)
GROUP BY is_account_takeover;
