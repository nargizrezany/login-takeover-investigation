-- Answers: did attackers fail before getting in? (Findings: working credentials)
-- Takeover logins with a failed login on the same account in the hour before
SELECT SUM(EXISTS (SELECT 1 FROM logins o
                   WHERE o.user_id = t.user_id
                     AND o.login_successful = 'False'
                     AND o.login_time < t.login_time
                     AND julianday(t.login_time) - julianday(o.login_time) <= 1.0/24)) AS with_failure_in_hour_before,
       COUNT(*) AS takeover_logins
FROM logins t
WHERE t.is_account_takeover = 'True';

-- Victims who never had a failed login at all
SELECT SUM(NOT EXISTS (SELECT 1 FROM logins o
                       WHERE o.user_id = v.user_id
                         AND o.login_successful = 'False')) AS victims_never_failed,
       COUNT(*) AS victims
FROM (SELECT DISTINCT user_id FROM logins WHERE is_account_takeover = 'True') v;
