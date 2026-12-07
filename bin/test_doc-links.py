#!/usr/bin/env python3
"""test_doc-links.py — offline check of the links in this repo's Markdown files.

Every relative link must name a file or directory that exists, and every #anchor must
match a heading in the target file, slugged the way GitHub does it (lowercase, punctuation
dropped, spaces to hyphens, -1, -2 ... for repeats). External links (http, https, mailto)
are not fetched. Exit status: the number of broken links.

Usage: test_doc-links.py   (from anywhere inside the repo)
"""

import os
import re
import subprocess
import sys

FENCE = re.compile(r"^\s*(```|~~~)")
HEADING = re.compile(r"^(#{1,6})\s+(.*?)\s*#*\s*$")
LINK = re.compile(r"\[[^\]]*\]\(\s*<?([^)\s>]+)>?(?:\s+\"[^\"]*\")?\s*\)")
CODE_SPAN = re.compile(r"`[^`]*`")
EXTERNAL = re.compile(r"^[a-z][a-z0-9+.-]*:", re.IGNORECASE)


def slug(text):
    text = CODE_SPAN.sub(lambda m: m.group(0)[1:-1], text).lower()
    return re.sub(r"[^\w\- ]", "", text).replace(" ", "-")


def prose_lines(path):
    """(line number, text) for every line outside fenced code blocks."""
    fenced = False
    with open(path, encoding="utf-8") as f:
        for n, line in enumerate(f, 1):
            if FENCE.match(line):
                fenced = not fenced
                continue
            if not fenced:
                yield n, line.rstrip("\n")


def anchors(path, cache={}):
    if path not in cache:
        seen = {}
        for _, line in prose_lines(path):
            m = HEADING.match(line)
            if m:
                s = slug(m.group(2))
                seen[s] = seen.get(s, -1) + 1
                if seen[s]:
                    seen[f"{s}-{seen[s]}"] = 0
        cache[path] = set(seen)
    return cache[path]


def main():
    root = subprocess.run(
        ["git", "rev-parse", "--show-toplevel"], capture_output=True, text=True, check=True
    ).stdout.strip()
    os.chdir(root)
    files = subprocess.run(
        ["git", "ls-files", "--cached", "--others", "--exclude-standard", "*.md"],
        capture_output=True, text=True, check=True,
    ).stdout.split()
    broken = 0
    for path in sorted(set(files)):
        if not os.path.exists(path):  # deleted in the work tree, still in the index
            continue
        for n, line in prose_lines(path):
            for target in LINK.findall(CODE_SPAN.sub("", line)):
                if EXTERNAL.match(target):
                    continue
                file_part, _, anchor = target.partition("#")
                dest = os.path.normpath(os.path.join(os.path.dirname(path), file_part)) if file_part else path
                problem = None
                if not os.path.exists(dest):
                    problem = "no such file"
                elif anchor and dest.endswith(".md") and anchor not in anchors(dest):
                    problem = f"no heading #{anchor} in {dest}"
                if problem:
                    broken += 1
                    print(f"{path}:{n}: {target}: {problem}")
    print(f"{broken} broken link(s) in {len(files)} Markdown file(s).")
    return min(broken, 255)


if __name__ == "__main__":
    sys.exit(main())
