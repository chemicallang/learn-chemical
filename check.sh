#!/usr/bin/env bash
# Regression test for the Chemical documentation site.
#
# Usage:
#   ./check.sh                 build into a temp dir with the local compiler
#                              (falls back to ./book when no compiler exists)
#   ./check.sh --book <dir>    validate an existing generated book
#
# Exits non-zero when a check fails.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SUMMARY="$ROOT/src/SUMMARY.md"
BOOK=""
WORK=""

usage() {
    sed -n '2,9p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

die() {
    echo "check.sh: $*" >&2
    exit 2
}

while [ $# -gt 0 ]; do
    case "$1" in
        --book)
            [ $# -ge 2 ] || die "--book needs a directory"
            BOOK="$2"
            shift 2
            ;;
        --book=*)
            BOOK="${1#*=}"
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            die "unknown option: $1"
            ;;
    esac
done

PYTHON=""
for candidate in python3 python; do
    if command -v "$candidate" >/dev/null 2>&1; then
        PYTHON="$candidate"
        break
    fi
done
[ -n "$PYTHON" ] || die "python3 (or python) is required for validation"

if [ -z "$BOOK" ]; then
    COMPILER="${CHEMICAL_COMPILER:-$ROOT/../../chemical/cmake-build-debug/TCCCompiler}"
    if [ -x "$COMPILER" ]; then
        WORK="$(mktemp -d "${TMPDIR:-/tmp}/chemical-docs-check.XXXXXX")"
        trap 'rm -rf "$WORK"' EXIT
        echo "Building docs generator with $COMPILER"
        "$COMPILER" "$ROOT/chemical.mod" -o "$WORK/docs.exe" >/dev/null
        echo "Generating book into $WORK/book"
        "$WORK/docs.exe" "$SUMMARY" -o "$WORK/book" \
            --index "$ROOT/src/index.html" \
            --favicon "$ROOT/assets/Favicon256.png" \
            --logo "$ROOT/assets/Logo512.png" \
            --description "Chemical Programming Language Documentation - A modern systems programming language" \
            --author "Chemical Lang Team" \
            --keywords "chemical,programming,language,compiler,systems,documentation" \
            --base-url "https://docs.chemicallang.com" >/dev/null
        BOOK="$WORK/book"
    else
        [ -d "$ROOT/book" ] || die "no compiler at $COMPILER and ./book is missing"
        echo "No compiler found; validating existing $ROOT/book"
        BOOK="$ROOT/book"
    fi
fi

[ -d "$BOOK" ] || die "book directory not found: $BOOK"

"$PYTHON" - "$BOOK" "$SUMMARY" <<'PY'
import html
import json
import os
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path
from urllib.parse import unquote, urlparse

book = Path(sys.argv[1]).resolve()
summary = Path(sys.argv[2])

fails = []
warns = []

expected = []
for link in re.findall(r"\[[^\]]*\]\(([^)]+)\)", summary.read_text(encoding="utf-8")):
    link = link.strip()
    if not link or link.startswith(("http://", "https://", "#", "mailto:")):
        continue
    link = link.split("#", 1)[0].split("?", 1)[0]
    if link.endswith(".md"):
        expected.append(link[:-3] + ".html")
    elif link.endswith(".html"):
        expected.append(link)

if not expected:
    fails.append("SUMMARY.md contains no page links")
if len(expected) != len(set(expected)):
    fails.append("SUMMARY.md lists a page more than once")
expected_set = set(expected)

html_files = {
    str(p.relative_to(book)).replace(os.sep, "/")
    for p in book.rglob("*.html")
}

for rel in sorted(expected_set - html_files):
    fails.append(f"{rel}: listed in SUMMARY.md but no HTML was generated")
for rel in sorted(html_files - expected_set - {"index.html"}):
    fails.append(f"{rel}: generated HTML is not listed in SUMMARY.md")


def text_of(inner):
    return html.unescape(re.sub(r"<[^>]*>", "", inner))


def js_slug(text):
    # Mirrors the runtime slugger in the generated theme JS.
    return re.sub(r"[^a-z0-9]+", "-", text.strip().lower()).strip("-")


def raw_slug(text):
    # Mirrors docgen's server-side TOC slugger (runs over raw HTML text).
    out = []
    last_dash = False
    for ch in text:
        if ("a" <= ch <= "z") or ("0" <= ch <= "9"):
            out.append(ch)
            last_dash = False
        elif "A" <= ch <= "Z":
            out.append(ch.lower())
            last_dash = False
        elif not last_dash and out:
            out.append("-")
            last_dash = True
    return "".join(out)


runtime_ids = {}
raw_to_runtime = {}
for rel in sorted(html_files):
    text = (book / rel).read_text(encoding="utf-8", errors="replace")
    ids = set(re.findall(r'\bid="([^"]+)"', text))
    pairs = {}
    for m in re.finditer(r"<h([23])\b[^>]*>(.*?)</h\1>", text, re.S):
        inner = m.group(2)
        runtime = js_slug(text_of(inner))
        ids.add(runtime)
        # docgen's TOC slug is computed on the heading text truncated at the
        # first closing tag, so mirror that when classifying known warnings.
        raw = raw_slug(inner.split("</", 1)[0].strip())
        if raw:
            pairs[raw] = runtime
    runtime_ids[rel] = ids
    raw_to_runtime[rel] = pairs

link_count = 0
for rel in sorted(html_files):
    text = (book / rel).read_text(encoding="utf-8", errors="replace")
    # Ignore code/script/style bodies: highlighted code such as `src = lab::`
    # is not an HTML attribute even though it looks like one.
    link_text = re.sub(
        r"<(?:pre|code|script|style)\b.*?</(?:pre|code|script|style)>",
        "",
        text,
        flags=re.S | re.I,
    )
    for m in re.finditer(
        r"""(?<![-\w])(?:href|src)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'=<>`]+))""",
        link_text,
        re.I,
    ):
        url = html.unescape(next(g for g in m.groups() if g is not None))
        if not url or url.startswith(("http://", "https://", "//", "mailto:", "data:", "javascript:", "tel:")):
            continue
        link_count += 1
        parsed = urlparse(url)
        path = unquote(parsed.path)
        if not path:
            target = rel
        elif path.startswith("/"):
            target = path.lstrip("/")
        else:
            target = os.path.normpath(os.path.join(os.path.dirname(rel), path)).replace(os.sep, "/")
        if not (book / target).exists():
            fails.append(f"{rel}: {url!r} points to missing file {target}")
            continue
        fragment = unquote(parsed.fragment)
        if not fragment or target not in runtime_ids:
            continue
        if fragment in runtime_ids[target]:
            continue
        runtime = raw_to_runtime.get(target, {}).get(fragment)
        if runtime is not None and runtime in runtime_ids[target]:
            warns.append(f"{rel}: TOC anchor {url!r} does not match the runtime heading id")
        else:
            fails.append(f"{rel}: {url!r} points to missing anchor #{fragment} in {target}")

# search_index.js
index_path = book / "search_index.js"
if not index_path.exists():
    fails.append("search_index.js is missing")
else:
    text = index_path.read_text(encoding="utf-8", errors="replace")
    m = re.search(r"window\.searchIndex\s*=\s*(\[.*\])\s*;?\s*$", text, re.S)
    if not m:
        fails.append("search_index.js does not contain a window.searchIndex array")
    else:
        try:
            data = json.loads(m.group(1))
        except json.JSONDecodeError as exc:
            fails.append(f"search_index.js is not valid JSON: {exc}")
            data = None
        if data is not None and not isinstance(data, list):
            fails.append("search_index.js window.searchIndex is not a JSON array")
        elif data is not None:
            links = []
            malformed = False
            for i, entry in enumerate(data):
                if not isinstance(entry, dict) or not isinstance(entry.get("link"), str):
                    fails.append(f"search_index.js entry {i} is not an object with a string link")
                    malformed = True
                else:
                    links.append(entry["link"])
            if not malformed:
                if len(links) != len(expected):
                    fails.append(f"search_index.js has {len(links)} entries, expected {len(expected)}")
                if set(links) != expected_set:
                    for rel in sorted(expected_set - set(links)):
                        fails.append(f"search_index.js is missing {rel}")
                    for rel in sorted(set(links) - expected_set):
                        fails.append(f"search_index.js has unexpected {rel}")

# sitemap.xml
sitemap_path = book / "sitemap.xml"
if not sitemap_path.exists():
    fails.append("sitemap.xml is missing")
else:
    try:
        tree = ET.parse(sitemap_path)
    except ET.ParseError as exc:
        fails.append(f"sitemap.xml is not valid XML: {exc}")
    else:
        locs = [el.text.strip() for el in tree.iter() if el.tag.endswith("loc") and el.text]
        rels = [urlparse(loc).path.lstrip("/") for loc in locs]
        if len(rels) != len(expected):
            fails.append(f"sitemap.xml has {len(rels)} <loc> entries, expected {len(expected)}")
        if set(rels) != expected_set:
            for rel in sorted(expected_set - set(rels)):
                fails.append(f"sitemap.xml is missing {rel}")
            for rel in sorted(set(rels) - expected_set):
                fails.append(f"sitemap.xml has unexpected {rel}")

# copied entry page and assets
for asset in ("index.html", "Favicon256.png", "Logo512.png", "search_index.js", "sitemap.xml"):
    if not (book / asset).exists():
        fails.append(f"{asset} was not copied into the book")

# rendered page bodies
for rel in sorted(html_files - {"index.html"}):
    text = (book / rel).read_text(encoding="utf-8", errors="replace")
    m = re.search(r'<div class="page-body">(.*?)</main>', text, re.S)
    body = m.group(1) if m else ""
    if len(html.unescape(re.sub(r"<[^>]+>", "", body)).strip()) < 20:
        fails.append(f"{rel}: page body is empty or unrendered")
        continue
    outside_pre = re.sub(r"<pre\b.*?</pre>", "", body, flags=re.S)
    outside_code = re.sub(r"<(?:code|script|style)\b.*?</(?:code|script|style)>", "", outside_pre, flags=re.S)
    if "```" in outside_code:
        fails.append(f"{rel}: raw code fence leaked outside a code block")
    for line in outside_code.splitlines():
        if re.match(r"^\s*#{1,6} ", re.sub(r"<[^>]*>", "", line)):
            fails.append(f"{rel}: unrendered markdown heading leaked: {line[:60]!r}")
            break
        if re.search(r"\]\([^)]+\.md\)", line):
            fails.append(f"{rel}: unrendered markdown link leaked: {line[:60]!r}")
            break

print(f"pages: {len(expected)}  html: {len(html_files)}  internal links checked: {link_count}")
if warns:
    reason = "on-this-page TOC anchors do not match the runtime heading ids (docgen bug)"
    print(f"WARN: {len(warns)} {reason}")
    for line in warns[:5]:
        print(f"  {line}")
    if len(warns) > 5:
        print(f"  ... {len(warns) - 5} more")
for line in fails:
    print(f"FAIL: {line}")

if fails:
    print(f"RESULT: FAIL ({len(fails)} failure(s), {len(warns)} warning(s))")
    sys.exit(1)
print(f"RESULT: PASS ({len(expected)} pages, {len(warns)} warning(s))")
PY
