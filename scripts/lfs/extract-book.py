#!/usr/bin/env python3
# SPDX-License-Identifier: 0BSD
"""Extract per-page command scripts from the chunked LFS HTML book.

Usage: extract-book.py BOOK_DIR WGET_LIST OUT_DIR CHAPTER[,CHAPTER...]

Each output script is named NN-<page>.sh and starts with a header that
records its source page and, when the page builds a package, a
"# pkg: <tarball>" line used by run-chapter.sh.  Test-suite blocks are
wrapped so that they only run when RUN_TESTS=1, with errexit disabled.

The extracted commands are LFS "computer instructions", licensed MIT by the
LFS project (LFS book, Appendix F), so generated scripts carry that SPDX
identifier rather than Curve's 0BSD.

Build-time only tool (Python is a build-time exception, ADR 0006).
"""
import html
import os
import re
import sys
from html.parser import HTMLParser


class Page(HTMLParser):
    def __init__(self):
        super().__init__()
        self.items, self.buf, self.mode = [], [], None
        self.title, self.in_title = "", False
        self.divs = []

    def in_optional_note(self):
        # Commands inside "note"/"important"/"tip" admonitions describe
        # optional or upgrade-only procedures; "warning" blocks are kept.
        return any(c.startswith("admon ") and c != "admon warning"
                   for c in self.divs)

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if tag == "title":
            self.in_title = True
        if tag == "div":
            self.divs.append(attrs.get("class") or "")
        if tag == "pre" and attrs.get("class") == "userinput":
            self._flush_p()
            self.mode, self.buf = "cmd", []
        elif tag == "p" and self.mode is None:
            self.mode, self.buf = "p", []

    def handle_endtag(self, tag):
        if tag == "title":
            self.in_title = False
        if tag == "div" and self.divs:
            self.divs.pop()
        if tag == "pre" and self.mode == "cmd":
            if not self.in_optional_note():
                self.items.append(("cmd", "".join(self.buf)))
            self.mode = None
        if tag == "p" and self.mode == "p":
            self._flush_p()

    def _flush_p(self):
        if self.mode == "p":
            self.items.append(("p", " ".join("".join(self.buf).split())))
            self.mode = None

    def handle_data(self, data):
        if self.in_title:
            self.title += data
        if self.mode:
            self.buf.append(data)


TEST_CMD = re.compile(
    r"make (-k )?(-j\S+ )?(check|test|tests)\b|make -k check|ninja test|"
    r"runtest|pytest|su tester|chown -R tester|make NON_ROOT|"
    r'grep "Timed out"|tests/run\.sh|test_harness|contrib/test_summary|'
    r"check-root|-U tester|gmp-check-log|plugin\.exp|test_plugin_glvs|"
    r"grep '\^FAIL:'|groupdel dummy")
TEST_PROSE = re.compile(r"\b(test|tests|testsuite|test suite)\b", re.I)

# Whole command blocks that are interactive or example-only: they open an
# editor, pager, or login shell, prompt for input, or leave the build shell.
# They would hang or abort a non-interactive build, so they are dropped
# (and recorded as comments) in every chapter.
INTERACTIVE = re.compile(
    r"(vim?|ex|nano|less|more|man|info)(\s.*)?"
    r"|exec\s.*\b(bash|sh|env)\b.*"
    r"|.*\s(/usr)?/bin/bash\s+--login"
    r"|logout|exit|source\s+~/\.bash_profile"
    r"|su(\s+-)?\s+\w+"
    r"|passwd\s+\w+"
    r"|tzselect",
    re.S)


def is_interactive(text):
    return bool(INTERACTIVE.fullmatch(text.strip()))


def key(s):
    return re.sub(r"[-_]", "", s.lower())


def tarball_for(title, tarballs):
    name = re.sub(r"^[0-9.]+\s+", "", title)
    name = re.sub(r"\s+-\s+Pass \d+$", "", name)
    name = re.sub(r"\s+API Headers$", "", name)
    name = re.sub(r"^.* from ", "", name)
    name = name.replace("::", "-")
    if " " in name or not re.search(r"\d", name):
        return None
    k = key(name)
    for t in tarballs:
        kt = key(t)
        if any(kt.startswith(k + sfx) for sfx in (".tar", ".tgz", "src.tar")):
            return t
    raise SystemExit(f"no tarball for page title {title!r}")


def main():
    book, wget_list, out, chapters = sys.argv[1:5]
    tarballs = [l.strip().rsplit("/", 1)[-1]
                for l in open(wget_list) if l.strip()]
    for ch in chapters.split(","):
        toc = open(f"{book}/{ch}/{ch}.html").read()
        pages = []
        for href in re.findall(r'href="([A-Za-z0-9_+-]+\.html)"', toc):
            if href not in pages and href != f"{ch}.html":
                pages.append(href)
        os.makedirs(f"{out}/{ch}", exist_ok=True)
        for i, page in enumerate(pages):
            p = Page()
            p.feed(open(f"{book}/{ch}/{page}").read())
            title = " ".join(p.title.split())
            cmds, prose = [], ""
            for kind, text in p.items:
                if kind == "p":
                    prose = text
                    continue
                text = html.unescape(text).strip("\n")
                if is_interactive(text):
                    cmds.append((None, prose, text))
                    continue
                is_test = bool(TEST_CMD.search(text)) or bool(
                    TEST_PROSE.search(prose) and re.search(r"check|test", text)
                    and "tester:x:" not in text)
                cmds.append((is_test, prose, text))
            if not cmds:
                continue
            pkg = tarball_for(title, tarballs) if ch not in ("chapter02",
                                                             "chapter04") else None
            with open(f"{out}/{ch}/{i:02d}-{page[:-5]}.sh", "w") as f:
                f.write("# SPDX-License-Identifier: MIT\n")
                f.write("# Generated from the LFS 12.4 book (Appendix F: "
                        "MIT License, Copyright Gerard Beekmans).\n")
                f.write(f"# page: {ch}/{page}\n# title: {title}\n")
                if pkg:
                    f.write(f"# pkg: {pkg}\n")
                for is_test, prose_text, text in cmds:
                    f.write(f"\n# >> {prose_text[:150]}\n")
                    if is_test is None:
                        f.write("# [curve] interactive/example command "
                                "skipped:\n")
                        f.write("".join(f"#   {l}\n"
                                        for l in text.splitlines()))
                    elif is_test:
                        f.write('if [ "${RUN_TESTS:-0}" = 1 ]; then\nset +e\n'
                                f"{text}\nset -e\nfi # TEST\n")
                    else:
                        f.write(text + "\n")


if __name__ == "__main__":
    main()
