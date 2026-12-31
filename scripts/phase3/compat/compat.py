#!/usr/bin/env python3
# SPDX-License-Identifier: 0BSD
# Compare curio against the GNU tools case by case.  Runs inside a container.
#   compat.py OUT.jsonl CASEFILE... (env: ONLY=tool,tool  MODE=curio-bin dir)
import os, sys, subprocess, tempfile, shutil, json, re

out = sys.argv[1]
files = sys.argv[2:]
only = set(filter(None, os.environ.get("ONLY", "").split(",")))
GNUPATH = "/p3/gnu:/usr/bin:/usr/sbin:/bin:/sbin"
CURPATH = os.environ.get("CURPATH", "/p3/cur:/p3/rest")
TIMEOUT = int(os.environ.get("CASE_TIMEOUT", "30"))

# Accepted differences: "TOOL LABEL" per line in cases/accepted.txt (# starts a
# comment).  A case that differs but is listed gets the status ACCEPTED instead
# of DIFF or RCDIFF; a listed case that passes stays PASS.
ACCEPTED = set()
_af = os.environ.get("ACCEPTED_FILE", "/p3/cases/accepted.txt")
if os.path.exists(_af):
    for _l in open(_af, encoding="utf-8"):
        _l = _l.split("#", 1)[0].split()
        if len(_l) == 2:
            ACCEPTED.add(tuple(_l))

def parse(fn):
    cases = []
    cur = None
    for line in open(fn, encoding="utf-8").read().split("\n"):
        m = re.match(r"^(\S+) ::: (\S+) ::: (.*)$", line)
        if m:
            cur = [m.group(1), m.group(2), m.group(3)]
            cases.append(cur)
        elif cur is not None and not line.startswith("# "):
            cur[2] += "\n" + line
        elif cur is None:
            continue
    for c in cases:
        c[2] = c[2].rstrip("\n")
    return cases

def run(code, path, label):
    d = tempfile.mkdtemp(prefix="p3t.", dir="/tmp")
    # The locale of every case: CASE_LC_ALL (default C); UNSET runs the case
    # with no LC_ALL at all.
    env = {"PATH": "/usr/bin:/bin", "LC_ALL": os.environ.get("CASE_LC_ALL", "C"), "TZ": "UTC", "HOME": d, "TERM": "dumb", "SHELL": "/bin/sh", "PWD": d}
    if env["LC_ALL"] == "UNSET":
        del env["LC_ALL"]
    subprocess.run(["sh", "/p3/cases/fixture.sh"], cwd=d, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    env["PATH"] = path
    fo_ = open(d + ".so", "wb"); fe_ = open(d + ".se", "wb")
    pr = subprocess.Popen(["sh", "-c", code], cwd=d, env=env, stdin=subprocess.DEVNULL,
                          stdout=fo_, stderr=fe_, start_new_session=True)
    try:
        rc = pr.wait(timeout=TIMEOUT)
        extra = b""
    except subprocess.TimeoutExpired:
        rc = 124
        extra = b"[driver timeout]"
    try:
        os.killpg(pr.pid, 9)
    except Exception:
        pass
    fo_.close(); fe_.close()
    so = open(d + ".so", "rb").read()
    se = open(d + ".se", "rb").read() + extra
    os.unlink(d + ".so"); os.unlink(d + ".se")
    shutil.rmtree(d, ignore_errors=True)
    norm = lambda b: b.decode("utf-8", "replace").replace(d, "$T")
    return norm(so), norm(se), rc

res = []
with open(out, "w") as fo:
    for fn in files:
        for tool, label, code in parse(fn):
            if only and tool not in only:
                continue
            g = run(code, GNUPATH, label)
            c = run(code, CURPATH, label)
            if g[2] == 124:
                status = "GNU-TIMEOUT"
            elif c[2] == 127 and "not found" in c[1]:
                status = "MISSING"
            elif c[2] == 124:
                status = "TIMEOUT"
            elif g[0] == c[0] and g[2] == c[2]:
                status = "PASS"
            elif g[0] == c[0] and g[2] != 0 and c[2] != 0:
                status = "PASS-rc"
            elif g[0] == c[0]:
                status = "RCDIFF"
            else:
                status = "DIFF"
            if status in ("DIFF", "RCDIFF") and (tool, label) in ACCEPTED:
                status = "ACCEPTED"
            rec = {"tool": tool, "label": label, "status": status, "code": code,
                   "gnu": {"out": g[0][:1500], "err": g[1][:300], "rc": g[2]},
                   "cur": {"out": c[0][:1500], "err": c[1][:300], "rc": c[2]}}
            fo.write(json.dumps(rec) + "\n")
            fo.flush()
            res.append((tool, status))
from collections import Counter
cnt = Counter(res)
tools = sorted(set(t for t, _ in res))
for t in tools:
    print(t, {s: n for (tt, s), n in cnt.items() if tt == t})
