# SPDX-License-Identifier: 0BSD
#
# Scan an image for scripts with a "#!" line and check that the interpreter of
# every one of them exists and is executable; no interpreter may be bash.
#
#   python3 -I shebang-scan.py [--allow FILE] [ROOT...]
#
# ROOT defaults to /.  Only regular files on the file system of the root are
# read (no /proc, /sys, /dev, /run, /tmp, /out), and a hard link is read once.
# An interpreter written as /usr/bin/env NAME (with "-S" and NAME=value
# words skipped) is looked up as NAME in PATH.  A problem is an interpreter
# that names bash (in any file), or that does not exist (in a file with an
# execute bit; a missing interpreter in a documentation example or a library
# module that nobody runs is only listed as "not executable").  FILE lists
# paths (one per line, "#" starts a comment) with a known problem: data files
# and programs of earlier phases; they are reported as "allowed".
# Output: a count per interpreter, then one line per file with a problem.  The
# exit status is the number of problems that are not allowed.
import os
import sys

SKIP = ("/proc", "/sys", "/dev", "/run", "/tmp", "/out", "/phase4", "/phase3", "/repo-scripts", "/src-lfs")
PATH = os.environ.get("PATH", "/opt/curve/bin:/usr/bin:/usr/sbin").split(":")

allow = set()
args = sys.argv[1:]
if args[:1] == ["--allow"]:
    with open(args[1]) as fh:
        for line in fh:
            line = line.split("#", 1)[0].strip()
            if line:
                allow.add(line)
    args = args[2:]
roots = args or ["/"]


def which(name):
    if name.startswith("/"):
        cands = [name]
    else:
        cands = [os.path.join(d, name) for d in PATH]
    for c in cands:
        if os.path.isfile(c) and os.access(c, os.X_OK):
            return c
    return None


def interpreter(line):
    words = line[2:].split()
    if not words:
        return "", ""
    prog = words[0]
    if os.path.basename(prog) == "env":
        for w in words[1:]:
            if w.startswith("-") or "=" in w:
                continue
            return prog, w
        return prog, ""
    return prog, prog


counts = {}
problems = []
allowed = []
notexec = []
seen = set()
nfiles = 0
for root in roots:
    for dp, dn, fn in os.walk(root):
        if dp == "/" or dp.startswith("/"):
            dn[:] = [d for d in dn if os.path.join(dp, d) not in SKIP]
        for f in fn:
            p = os.path.join(dp, f)
            try:
                if os.path.islink(p) or not os.path.isfile(p):
                    continue
                st = os.stat(p)
                key = (st.st_dev, st.st_ino)
                if key in seen:
                    continue
                seen.add(key)
                with open(p, "rb") as fh:
                    head = fh.read(512)
            except OSError:
                continue
            if head[:2] != b"#!":
                continue
            nfiles += 1
            line = head.split(b"\n", 1)[0].decode("latin-1").strip()
            prog, target = interpreter(line)
            counts[line] = counts.get(line, 0) + 1
            why = None
            if "bash" in line:
                why = "interpreter names bash: " + line
            elif not target:
                why = "no interpreter: " + line
            elif which(target) is None:
                why = "interpreter %s does not exist: %s" % (target, line)
                if not os.access(p, os.X_OK):
                    notexec.append("%s: %s" % (p, why))
                    continue
            if why:
                (allowed if p in allow else problems).append("%s: %s" % (p, why))

print("scripts with a #! line: %d" % nfiles)
for line, n in sorted(counts.items(), key=lambda kv: (-kv[1], kv[0]))[:40]:
    print("%6d  %s" % (n, line))
for a in notexec:
    print("not executable: " + a)
for a in allowed:
    print("allowed: " + a)
for q in problems:
    print("FAIL: " + q)
print("problems: %d, allowed: %d, not executable: %d" % (len(problems), len(allowed), len(notexec)))
sys.exit(len(problems))
