"""Writes a copy of a hooks file with the commented examples activated.

Used by the tests (all examples must compile and run in both engines) and to
produce customer demo files.
Usage: python tools/activate-hook-examples.py <hooks.xsl> <out.xsl> [--only hook-a,hook-b]
       --only activates just the examples inside the named hook templates.
"""
import argparse
import re

ap = argparse.ArgumentParser()
ap.add_argument("src")
ap.add_argument("dst")
ap.add_argument("--only", help="comma separated hook template names")
a = ap.parse_args()
only = set(a.only.split(",")) if a.only else None

text = open(a.src, encoding="utf-8").read()
head, sep, body = text.partition("<xsl:stylesheet")


def activate(m):
    inner = m.group(1)
    # keep the first line (description) as comment, activate the code below it
    first, _, code = inner.partition("\n")
    return ("<!--" + first + " -->\n" + code) if "<" in code else m.group(0)


def per_template(m):
    if only is not None and m.group(1) not in only:
        return m.group(0)
    return re.sub(r"<!--(.*?)-->", activate, m.group(0), flags=re.S)


body = re.sub(r'<xsl:template name="([\w-]+)">.*?</xsl:template>', per_template, body, flags=re.S)
open(a.dst, "w", encoding="utf-8").write(head + sep + body)
print(f"{a.dst}: examples activated in {', '.join(sorted(only)) if only else 'all hooks'}")
