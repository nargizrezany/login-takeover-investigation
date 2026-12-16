import sqlite3
import collections
import anthropic

DB_PATH = "/Users/nargiz/Documents/login-project/login_sample.db"
USER_ID = 8734871856565338780

# What my investigation already knows (Weeks 1-4)
KNOWN_SHARED = ("10.0.11.", "10.0.77.", "10.0.160.")
KNOWN_ATTACK_NETS = ("91.240.236.", "5.180.170.")
KNOWN_FINGERPRINTS = ("Chrome 79.0.3945.192.218", "Chrome 79.0.3945.192.205")

# 1. Get the login history
conn = sqlite3.connect(DB_PATH)
cur = conn.cursor()
cur.execute("""
    SELECT login_time, ip, country, browser, device_type,
           login_successful, is_attack_ip, is_account_takeover
    FROM logins
    WHERE user_id = ?
    ORDER BY login_time
""", (USER_ID,))
rows = cur.fetchall()
conn.close()

header = "row | login_time | ip | country | browser | device | success | attack_ip | takeover"
lines = [str(i) + " | " + " | ".join(str(v) for v in r) for i, r in enumerate(rows, 1)]
history = header + "\n" + "\n".join(lines)

# 2. Python calculates the facts (no counting by Claude)
def rows_where(cond):
    return [i for i, r in enumerate(rows, 1) if cond(r)]

def fmt(ids):
    return ", ".join(str(i) for i in ids) if ids else "none"

facts = []
facts.append("Total logins: %d (rows 1-%d), from %s to %s" % (len(rows), len(rows), rows[0][0], rows[-1][0]))
failed = rows_where(lambda r: r[5] == "False")
facts.append("Failed logins: %d (rows %s)" % (len(failed), fmt(failed)))
tk = rows_where(lambda r: r[7] == "True")
facts.append("Rows labeled takeover=True: %d (rows %s)" % (len(tk), fmt(tk)))
atk = rows_where(lambda r: r[6] == "True")
facts.append("Rows with attack_ip=True: %d (rows %s)" % (len(atk), fmt(atk)))
cc = collections.Counter(rows[i - 1][2] for i in atk)
facts.append("Countries among attack_ip rows: " + ", ".join("%s %d" % (k, v) for k, v in cc.most_common()))

ip_counts = collections.Counter(r[1] for r in rows)
repeated = []
for ip, n in ip_counts.items():
    if n > 1:
        ids = rows_where(lambda r, ip=ip: r[1] == ip)
        repeated.append("%s used %d times (rows %s)" % (ip, n, fmt(ids)))
facts.append("IPs used more than once: " + ("; ".join(repeated) if repeated else "none"))

for b in dict.fromkeys(r[3] for r in rows):
    ids = rows_where(lambda r, b=b: r[3] == b)
    facts.append("Browser %s: %d logins, first %s, last %s (rows %s)" % (
        b, len(ids), rows[ids[0] - 1][0][:10], rows[ids[-1] - 1][0][:10], fmt(ids)))

shared = rows_where(lambda r: r[1].startswith(KNOWN_SHARED))
facts.append("Rows from known shared networks: %d (rows %s)" % (len(shared), fmt(shared)))
fp = rows_where(lambda r: r[3] in KNOWN_FINGERPRINTS)
facts.append("Rows with known attacker fingerprints: %d (rows %s)" % (len(fp), fmt(fp)))
an = rows_where(lambda r: r[1].startswith(KNOWN_ATTACK_NETS))
facts.append("Rows from known attacker networks: %d (rows %s)" % (len(an), fmt(an)))

facts_text = "\n".join("- " + f for f in facts)

# 3. Ask Claude, with context and stricter rules
prompt = """You are a Trust & Safety analyst. Write a case summary for another analyst about one user account.

KNOWN CONTEXT (from my earlier investigation of the whole dataset):
- Known shared networks: 10.0.11.x, 10.0.77.x, 10.0.160.x. Many real users log in from them (about 70 to 200 users per IP). A login from them is NOT evidence of an attacker by itself.
- Known attacker browser fingerprints: Chrome 79.0.3945.192.218 and Chrome 79.0.3945.192.205 (rare among normal users, common in takeovers).
- Known attacker networks: 91.240.236.x and 5.180.170.x.
- The attack_ip and takeover labels come from the dataset and are known to be incomplete.

FACTS (calculated by Python; use these for all numbers, do not recount):
%s

RULES:
- Every claim must cite row numbers in brackets, for example [rows 5-7].
- Start each bullet with (Fact) if it comes directly from the data or FACTS, or (Interpretation) if it is your reading of the data.
- Do not guess. If something is unclear, say so.

SECTIONS:
1. What happened (main events, with dates)
2. Signals of account takeover
3. The attacker's logins (IPs, countries, browsers, devices)
4. Uncertain logins: logins you cannot confidently assign to the owner or the attacker, and why
5. Recommended action
6. Limits: what this data cannot tell us

LOGIN HISTORY:
%s""" % (facts_text, history)

client = anthropic.Anthropic()
message = client.messages.create(
    model="claude-sonnet-5-5",
    max_tokens=8000,
    messages=[{"role": "user", "content": prompt}],
)
summary = "".join(b.text for b in message.content if b.type == "text")

print("=== FACTS (calculated by Python) ===")
print(facts_text)
print("\n=== CLAUDE'S CASE SUMMARY (version 2) ===")
print(summary)

with open("case_v2_%d.txt" % USER_ID, "w") as f:
    f.write("FACTS\n" + facts_text + "\n\nSUMMARY\n" + summary)
print("\n(Saved to case_v2_%d.txt)" % USER_ID)
