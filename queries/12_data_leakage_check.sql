-- Answers: could the fingerprint and the IP block have been found from the build months alone? (Detection rule: data-leakage check)
SELECT CASE WHEN login_time < '2020-07-01'
            THEN '1) Feb-Jun (build)' ELSE '2) Jul-Nov (test)' END AS period,
       SUM(is_account_takeover = 'True') AS takeovers,
       SUM(is_account_takeover = 'True'
           AND browser = 'Chrome 79.0.3945.192.218') AS takeovers_with_fingerprint,
       SUM(is_account_takeover = 'True'
           AND ip LIKE '91.240.236.%') AS takeovers_from_ip_block,
       SUM(is_account_takeover = 'False'
           AND browser = 'Chrome 79.0.3945.192.218') AS legitimate_with_fingerprint
FROM logins
WHERE login_time < '2020-12-01'
GROUP BY period
ORDER BY period;
