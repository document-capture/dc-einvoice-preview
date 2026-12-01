"""Option A test build: core stylesheet that loads the customer hooks from a
second file in the same zip (xsl:include), instead of merging them.

dist/option-a/<format>-option-a-<name>.zip contains
  <format>-preview.xsl   core + shared library, includes customer-hooks.xsl
  customer-hooks.xsl     the customer's file (only file the customer edits)
  xrechnung-html.xsl     passthrough: BC runs this hard-coded file name as step 2 on
                         all templates whose code contains XRECH (src/package/)

Works only where the DC conversion service unpacks a zip; a single uploaded .xsl or the
in-BC route cannot resolve the include.
Usage: python tools/build-option-a.py <format> <name> <customer-hooks.xsl>
Versioning: the core file and the passthrough are tracked in VERSION.lock under
"<format>-option-a"; a change bumps the Hotfix part of VERSION like build.py.
The customer-hooks.xsl content is customer data and never bumps the version.
"""
import hashlib
import json
import pathlib
import sys
import tempfile
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
import build  # noqa: E402

fmt, name, hooks = sys.argv[1], sys.argv[2], pathlib.Path(sys.argv[3])
cfg = build.FORMATS[fmt]
version = (ROOT / "VERSION").read_text(encoding="utf-8").strip()

with tempfile.TemporaryDirectory() as tmp:
    stub = pathlib.Path(tmp) / "include-stub.xsl"
    stub.write_text(
        '<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">\n'
        '  <xsl:include href="customer-hooks.xsl"/>\n</xsl:stylesheet>\n', encoding="utf-8")
    text = build.render(cfg, stub)

passthrough = (ROOT / "src" / "package" / "xrechnung-html.xsl").read_bytes()
lock_file = ROOT / "VERSION.lock"
lock = json.loads(lock_file.read_text(encoding="utf-8")) if lock_file.exists() else {}
key = f"{fmt}-option-a"
digest = hashlib.sha256(text.encode("utf-8") + passthrough).hexdigest()
if lock.get(key) != digest:
    version = build.bump_hotfix(version)
    (ROOT / "VERSION").write_text(version + "\n", encoding="utf-8")
    lock[key] = digest
    lock_file.write_text(json.dumps(lock, indent=2) + "\n", encoding="utf-8")
    print(f"option A package changed -> version {version}")

text = (text.replace("CUSTOMER HOOKS (edit here)", "CUSTOMER HOOKS: loaded from customer-hooks.xsl in the same zip (edit that file, not this one)")
            .replace("Customer changes: only in the section CUSTOMER HOOKS below.", "Customer changes: only in customer-hooks.xsl (same zip).")
            .replace(build.VERSION_LINE, f"{version} (option A: zip with customer-hooks.xsl)")
            .replace("@@FOOTER_VERSION@@", version))

out = ROOT / "dist" / "option-a"
out.mkdir(parents=True, exist_ok=True)
zpath = out / f"{fmt}-option-a-{name}.zip"
with zipfile.ZipFile(zpath, "w", zipfile.ZIP_DEFLATED) as z:
    z.writestr(f"{fmt}-preview.xsl", text.encode("utf-8"))
    z.write(hooks, "customer-hooks.xsl")
    z.writestr("xrechnung-html.xsl", passthrough)
print(f"{zpath}: {fmt}-preview.xsl + customer-hooks.xsl ({hooks}) + xrechnung-html.xsl")
