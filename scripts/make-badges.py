#!/usr/bin/env python3
"""Draws the README's static badges as SVG files in Design/badges/, in the flat badge style.

They live in the repository so they never depend on an outside badge service. The "Release
badge" action runs this for every published release:  python3 scripts/make-badges.py <tag>
Given a tag, it stores it as RELEASE below and in the README's alt text, then redraws the badges.
"""
import re
import sys
from pathlib import Path

RELEASE = "v1.0-beta.7.1"

BADGES = {
    "ios.svg": ("iOS", "27.1+", "#000000"),
    "release.svg": ("release", RELEASE, "#e05d44"),
}

def width(text: str) -> int:
    # Verdana 11px, the usual badge font: about 6.5 px a character, wider for capitals and digits.
    w = 0.0
    for c in text:
        w += 7.5 if c.isupper() else 7.0 if c.isdigit() else 3.5 if c in ".,:;|!il" else 6.5
    return int(round(w)) + 10

def svg(label: str, value: str, colour: str) -> str:
    lw, vw = width(label), width(value)
    total = lw + vw
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="{total}" height="20" role="img" aria-label="{label}: {value}">
<title>{label}: {value}</title>
<linearGradient id="s" x2="0" y2="100%"><stop offset="0" stop-color="#bbb" stop-opacity=".1"/><stop offset="1" stop-opacity=".1"/></linearGradient>
<clipPath id="r"><rect width="{total}" height="20" rx="3" fill="#fff"/></clipPath>
<g clip-path="url(#r)"><rect width="{lw}" height="20" fill="#555"/><rect x="{lw}" width="{vw}" height="20" fill="{colour}"/><rect width="{total}" height="20" fill="url(#s)"/></g>
<g fill="#fff" text-anchor="middle" font-family="Verdana,Geneva,DejaVu Sans,sans-serif" font-size="11">
<text x="{lw / 2}" y="15" fill="#010101" fill-opacity=".3">{label}</text><text x="{lw / 2}" y="14">{label}</text>
<text x="{lw + vw / 2}" y="15" fill="#010101" fill-opacity=".3">{value}</text><text x="{lw + vw / 2}" y="14">{value}</text>
</g></svg>
'''

root = Path(__file__).resolve().parent.parent
if len(sys.argv) > 1:
    tag = sys.argv[1].strip()
    if not re.fullmatch(r"v[0-9][0-9A-Za-z.\-]*", tag):
        sys.exit(f"Not a version tag: {tag!r}")
    RELEASE = tag
    me = Path(__file__).resolve()
    me.write_text(re.sub(r'^RELEASE = ".*"$', f'RELEASE = "{tag}"', me.read_text(), count=1, flags=re.M))
    readme = root / "README.md"
    readme.write_text(re.sub(r'alt="Latest release: [^"]*"', f'alt="Latest release: {tag}"', readme.read_text()))
    BADGES["release.svg"] = ("release", RELEASE, BADGES["release.svg"][2])

out = root / "Design" / "badges"
out.mkdir(parents=True, exist_ok=True)
for name, (label, value, colour) in BADGES.items():
    (out / name).write_text(svg(label, value, colour))
    print("wrote", out / name)
