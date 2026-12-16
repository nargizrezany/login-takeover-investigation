-- Answers: does impossible travel catch takeovers, and at what cost? (Detection rule: why impossible travel only challenges)
-- A login from a different country than the same account's login in the previous 2 hours
SELECT t.is_account_takeover, COUNT(*) AS logins
FROM logins t
WHERE EXISTS (SELECT 1 FROM logins o
              WHERE o.user_id = t.user_id
                AND o.country <> t.country
                AND o.login_time < t.login_time
                AND julianday(t.login_time) - julianday(o.login_time) <= 2.0/24)
GROUP BY t.is_account_takeover;
