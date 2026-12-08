#!/usr/bin/env python3
"""Split the master changelog into one file per release.

Usage: python3 tools/changelog.py
Reads changelog/CHANGELOG.md (the master: every release, newest first; edit only this one) and writes:
  changelog/<version>.md  one release each, ready to paste into CurseForge
  changelog/latest.md     the newest release (the release workflow uploads it as the CurseForge changelog)
Checks that the newest heading matches "## Version:" in the TOC. tools/package.sh runs this.
"""
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
DIR = os.path.join(ROOT, "changelog")
MASTER = os.path.join(DIR, "CHANGELOG.md")


def main():
    text = open(MASTER, encoding="utf-8").read()
    parts = re.split(r"^## \[([^\]]+)\]\s*$", text, flags=re.M)
    releases = [(parts[i].strip(), parts[i + 1].strip()) for i in range(1, len(parts), 2)]
    if not releases:
        sys.exit("no '## [x.y.z]' headings in " + MASTER)
    for version, body in releases:
        with open(os.path.join(DIR, version + ".md"), "w", encoding="utf-8") as f:
            f.write("# Click Cast Crib Sheet " + version + "\n\n" + body + "\n")
    newest, body = releases[0]
    with open(os.path.join(DIR, "latest.md"), "w", encoding="utf-8") as f:
        f.write("# Click Cast Crib Sheet " + newest + "\n\n" + body + "\n")
    toc = open(os.path.join(ROOT, "ClickCastCribSheet.toc"), encoding="utf-8").read()
    m = re.search(r"^## Version:\s*(\S+)", toc, flags=re.M)
    if not m or m.group(1) != newest:
        sys.exit("TOC version %s does not match the newest changelog heading %s" % (m and m.group(1), newest))
    print("changelog: %d releases, latest %s" % (len(releases), newest))


if __name__ == "__main__":
    main()
