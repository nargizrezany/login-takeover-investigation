# Queries

Each file answers one question from the case report. Run them in SQLite against a table named `logins`, loaded from the Login Data Set for Risk-Based Authentication.

Conventions used in every query:

- Flag columns (`login_successful`, `is_attack_ip`, `is_account_takeover`) are stored as the text values `'True'` and `'False'`.
- `login_time` is stored as text in ISO format, so it sorts and compares correctly and works with `julianday()`.
- "Build months" are February to June 2020 (`login_time < '2020-07-01'`); the "holdout set" is July 2020 to the end of the data (February 2021); all of its labeled takeovers fall in July to November 2020.

For speed on the per-user queries, create this index once:

```sql
CREATE INDEX idx_user_time ON logins(user_id, login_time);
```
