"""Debug zips for Option A (the standard zip with xsl:include failed in BC).

Each zip changes one thing compared to dist/option-a/cii-option-a-standard.zip:
  D1-diagnose   cii-preview.xsl is a small XSLT 2.0 report: base URI, which files
                of the zip are reachable, engine version. Tells us where DC runs it.
  D2-singlefile only the merged single file (no include) inside a zip:
                do zips work at all on this template right now?
  D3-import     xsl:import (first element, like the Phase 0 probe) instead of xsl:include
  D4-include    same as the failed standard zip, but zip entries written with normal
                file attributes (the failed zip had none on cii-preview.xsl)
In every zip the entry file is cii-preview.xsl; select it for invoice and credit memo.
Usage: python tools/build-option-a-debug.py
"""
import pathlib
import sys
import tempfile
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
import build  # noqa: E402

cfg = build.FORMATS["cii"]
version = (ROOT / "VERSION").read_text(encoding="utf-8").strip()
hooks = (ROOT / "src" / "hooks" / "cii-hooks.xsl").read_bytes()
out = ROOT / "dist" / "option-a" / "debug"
out.mkdir(parents=True, exist_ok=True)


def core(stub_body, label):
    with tempfile.TemporaryDirectory() as tmp:
        stub = pathlib.Path(tmp) / "stub.xsl"
        stub.write_text('<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">\n'
                        f"  {stub_body}\n</xsl:stylesheet>\n", encoding="utf-8")
        text = build.render(cfg, stub)
    return (text.replace(build.VERSION_LINE, f"{version} ({label})")
                .replace("@@FOOTER_VERSION@@", f"{version} ({label})")).encode("utf-8")


def write_zip(name, entries):
    path = out / f"cii-{name}.zip"
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as z:
        for arcname, data in entries:
            info = zipfile.ZipInfo(arcname, date_time=(2026, 12, 1, 12, 0, 0))
            info.external_attr = 0o100666 << 16          # regular file, rw (as in the probe zips)
            info.compress_type = zipfile.ZIP_DEFLATED
            z.writestr(info, data)
    print(path.relative_to(ROOT), [a for a, _ in entries])


DIAGNOSE = """<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet version="2.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
  <xsl:output method="xml" omit-xml-declaration="yes"/>
  <xsl:template match="/">
    <xsl:variable name="base" select="static-base-uri()"/>
    <html><head><meta charset="UTF-8"/><title>Option A diagnose</title></head>
    <body style="font:14px Segoe UI,Arial">
      <h1>Option A diagnose</h1>
      <table border="1" cellpadding="4">
        <tr><th>static-base-uri()</th><td><xsl:value-of select="$base"/></td></tr>
        <tr><th>base-uri(/) (input)</th><td><xsl:value-of select="base-uri(/)"/></td></tr>
        <tr><th>Input root</th><td><xsl:value-of select="name(/*)"/></td></tr>
        <tr><th>Engine</th><td><xsl:value-of select="system-property('xsl:product-name')"/> <xsl:value-of select="system-property('xsl:product-version')"/></td></tr>
        <xsl:for-each select="('customer-hooks.xsl', 'cii-preview.xsl', 'sub/marker.xml')">
          <xsl:variable name="u" select="if ($base != '') then resolve-uri(., $base) else ."/>
          <tr><th>doc-available('<xsl:value-of select="."/>')</th>
              <td><xsl:value-of select="doc-available($u)"/> – <xsl:value-of select="$u"/></td></tr>
        </xsl:for-each>
      </table>
    </body></html>
  </xsl:template>
</xsl:stylesheet>
"""

single = (ROOT / "dist" / "cii-preview.xsl").read_bytes()
write_zip("D1-diagnose", [("cii-preview.xsl", DIAGNOSE.encode("utf-8")),
                          ("customer-hooks.xsl", hooks),
                          ("sub/marker.xml", b"<marker>ok</marker>")])
write_zip("D2-singlefile", [("cii-preview.xsl", single)])
write_zip("D3-import", [("cii-preview.xsl", core('<xsl:import href="customer-hooks.xsl"/>', "D3 import")),
                        ("customer-hooks.xsl", hooks)])
write_zip("D4-include", [("cii-preview.xsl", core('<xsl:include href="customer-hooks.xsl"/>', "D4 include")),
                         ("customer-hooks.xsl", hooks)])
