-- Answers: does requiring "new for this account" make the fingerprint precise? (Detection rule: why the rule starts strict)
-- Fingerprint AND new for this account, split by label
SELECT t.is_account_takeover, COUNT(*) AS logins
FROM logins t
WHERE t.browser = 'Chrome 79.0.3945.192.218'
  AND NOT EXISTS (SELECT 1 FROM logins o
                  WHERE o.user_id = t.user_id
                    AND o.browser = t.browser
                    AND o.login_time < t.login_time)
GROUP BY t.is_account_takeover;

-- For comparison: fingerprint OR known attack IP
SELECT is_account_takeover, COUNT(*) AS logins
FROM logins
WHERE browser = 'Chrome 79.0.3945.192.218' OR is_attack_ip = 'True'
GROUP BY is_account_takeover;
