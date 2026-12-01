# Archive: Option A – customer hooks as a separate file in a zip

**Status: tested OK in BC on 2026-12-01 (v1.0.4), not pursued.**

Idea: the delivered core stylesheet loads `customer-hooks.xsl` with `xsl:include`
from the same zip, so customers keep their changes in their own file and core
updates do not touch it.

Why it was not pursued:
- There is no process in Business Central / Document Capture for handling and
  maintaining zip packages per customer; customers upload one `.xsl` per template.
- It only works where the DC conversion service unpacks a zip. A single uploaded `.xsl` and
  the possible in-BC route (.NET `XslCompiledTransform`) cannot resolve the include.

Decision: customer changes are made directly in the section **CUSTOMER HOOKS**
of the delivered `.xsl` (see `../../docs/Kundenanleitung-Anpassungen.md`).

What we learned and kept (README, section "Upload to Business Central"): on
templates whose code contains `XRECH`, BC runs a hard-coded second step with the
file name `xrechnung-html.xsl` from the upload. A zip without that file fails in
step 2 and BC silently keeps the old preview.

Contents (as used in the test, not maintained):

| Path | Purpose |
|---|---|
| `TEST-OPTION-A.md` | BC test steps and results |
| `tools/build-option-a.py` | built the zip packages (expects to run from `tools/`, imports `build.py`) |
| `tools/build-option-a-debug.py` | diagnostic zips D1–D4 |
| `src/package/xrechnung-html.xsl` | passthrough for the hard-coded step 2 |
| `examples/cii-customer-hooks-*.xsl` | standard and customised hooks files used in the test |
