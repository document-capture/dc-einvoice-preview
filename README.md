# dc-einvoice-preview

[![CI](https://github.com/document-capture/dc-einvoice-preview/actions/workflows/ci.yml/badge.svg)](https://github.com/document-capture/dc-einvoice-preview/actions/workflows/ci.yml)

**Download:** the stylesheets of every version are attached to the
[Releases](https://github.com/document-capture/dc-einvoice-preview/releases).

XSLT 1.0 stylesheets that turn e-invoices (CII and UBL) into a fast, readable HTML
preview in Continia Document Capture for Business Central – replacing the slow
KoSIT conversion chain. One self-contained `.xsl` per format, uploaded directly to
the DC template; customers extend it through ten hooks.

## Where the conversion runs

Business Central itself does not transform the XML. Document Capture sends the
e-invoice and the stylesheet to a conversion service and stores the HTML it gets
back:

| Setup | Conversion service | Engine |
|---|---|---|
| **Standard Document Capture** | **Continia Online** (Continia's cloud services). The internals are not documented for us. | **Saxon HE 9.9.1.4 (.NET)** – measured with a probe stylesheet that reports its own processor (Phase 0, 2026-11-30/12-01) |
| On-premises without online access | **DC FileAPI** – a separate per-tenant extension (PTE) by the author of this repo, not part of the Continia product. It hosts a local service that does the same conversion. | assumed to behave like Continia Online (.NET, Saxon); not measured separately |
| Possible future route | inside BC via AL (.NET `XslCompiledTransform`, e.g. *XML DOM Management*) – no service at all | XSLT 1.0 only |

The stylesheets are therefore written in **XSLT 1.0** and tested on both engines:

| Engine | Stands for | Mirror in this repo |
|---|---|---|
| Saxon HE 9.9.1.4 (.NET) | the DC conversion service (Continia Online; the FileAPI PTE) | `tools/DcEngines.ps1` → `Invoke-DcSaxonStep` |
| .NET `XslCompiledTransform` | the possible in-BC route | `tools/DcEngines.ps1` → `Invoke-DcXslt10` |

Should Continia Online ever change its Saxon version, the probe is the way to
find out; XSLT 1.0 stylesheets keep working on any newer Saxon.

Background and measurements – how BC calls the stylesheets, the measured engine,
why XSLT 1.0, why one file: [docs/background.md](docs/background.md).

## Formats

| Format | Output | Status |
|---|---|---|
| CII (XRechnung CII, Factur-X, ZUGFeRD) | `dist/cii-preview.xsl` | ready, tested in BC |
| UBL (XRechnung UBL, Peppol BIS 3, EHF; Invoice and CreditNote, also in an SBDH envelope) | `dist/ubl-preview.xsl` | ready, tested in BC |

## Versions

`VERSION` = **Major.ServicePack.Hotfix**, one number for all formats. `build.py`
bumps the **Hotfix** part automatically whenever a delivered stylesheet changes
(content hashes in `VERSION.lock`); Major and ServicePack are changed by hand only.
The version is in the comment at the top of every generated file.

| Version | Change |
|---|---|
| 1.0.0 | CII preview |
| 1.0.1 | UBL preview; Skonto/Verzug lines (`#SKONTO#TAGE=14#PROZENT=2.00#`) as sentences; item attributes below the item name |
| 1.0.2 | UBL header recognises EHF |
| 1.0.3 | Version shown in small grey text at the bottom of the preview ("(kundenspezifisch)" when built with customer hooks) |
| 1.0.4 | No change of the preview output; version bumped while testing Option A (customer hooks in a separate file of a zip – tested OK, not pursued, see `archive/option-a/`) |
| 1.0.5 | Delivered file keeps the hooks guide (rules, parameters) and marks the end of the CUSTOMER HOOKS section |
| 1.0.6 | Hooks guide written for customers (how to switch an example on, testing, taking over a new version) |
| 1.0.7 | Hooks guide in the file points to the English and the German customer guide |

## Structure

```
src/core/common.xsl     shared library: output, CSS (Continia colours), helpers, code lists
src/core/cii.xsl        CII rendering, calls a hook in every section
src/core/ubl.xsl        UBL rendering (Invoice + CreditNote), same layout and hooks
src/hooks/<format>-hooks.xsl customer hooks: empty templates with commented examples
build.py                merges hooks + core + common into dist/<format>-preview.xsl
tests/<format>/*.xml    test documents (public examples only - no real customer invoices)
tests/example-xml/      local samples, may be real invoices: git-ignored, format detected by root element
examples/               customer hooks demo files (column, header field, item text switched on)
dist/examples/          the demo stylesheets built from them (test plan, section C)
tools/run-tests.ps1     runs all tests through both engines
tools/get-saxon.ps1     downloads Saxon-HE 9.9.1.4 from NuGet (once per machine / CI run)
tools/activate-hook-examples.py  switches commented hook examples on (tests, demo files)
docs/background.md      investigation results: how BC calls stylesheets, engine, design reasons
docs/Customer-Guide-Customization.md  customer guide (English): how to change the preview
docs/Kundenanleitung-Anpassungen.md   the same guide in German - always update both
TESTPLAN-BC.md          manual test plan in Business Central
archive/option-a/       tested but not pursued: customer hooks as separate file in a zip
VERSION, VERSION.lock   version (Major.ServicePack.Hotfix) and content hashes for auto bump
```

## Build and test

```powershell
powershell -ExecutionPolicy Bypass -File tools\get-saxon.ps1   # once
python build.py
powershell -ExecutionPolicy Bypass -File tools\run-tests.ps1    # report: out\report.md
```

`run-tests.ps1` checks every test XML:
1. Saxon 9.9 (DC conversion service), one step, stylesheet uploaded as .xsl
2. Saxon, two steps (same file as main and secondary) – must give the same result
3. .NET `XslCompiledTransform` (in-BC route)

and fails if a preview is missing, the output is not well-formed XML, an element
like `<b/>` is self-closed (breaks the HTML layout), or Saxon and .NET differ.
`-Extra <folder>` adds more XML files, `-Quick` skips the two-step run.

New test file: drop the XML into `tests/<format>/` and run the tests. Files in other
folders under `tests/` (or `-Extra`) are routed by their root element
(`CrossIndustryInvoice` → cii, `Invoice`/`CreditNote` → ubl).

### CI and releases

`.github/workflows/ci.yml` runs on every push and pull request (Windows runner,
Windows PowerShell 5.1, Saxon cached):

1. `python build.py` – fails if `VERSION` / `VERSION.lock` change, i.e. a stylesheet
   was changed and committed without running the build locally.
2. `tools/run-tests.ps1` – all tests in both engines; the report appears in the
   run summary, stylesheets and report are kept as run artifact.
3. On `main` only: if there is no release `v<VERSION>` yet, it creates one with
   `cii-preview.xsl`, `ubl-preview.xsl` and both customer guides attached; the
   release text is the row of the version table below.

So a new version is published by: change `src/`, run `python build.py` (bumps the
Hotfix), add the row to the version table, commit, push to `main`.

## Rules for the stylesheets

- XSLT/XPath **1.0** only: no `if-then-else`, `tokenize()`, `xsl:function`, `xsl:try`,
  inline functions, `xsl:evaluate`.
- No `xsl:import` / `xsl:include` / `document()` in the delivered file (Peppol and the
  in-BC route cannot resolve files) – `build.py` merges everything into one file.
- Output is well-formed XML without DOCTYPE, so the file also works as step 1 of a
  two-step template; HTML input (a previous step) is passed through unchanged.
- Never output an element that can be empty except `td`/`th`: guard it with
  `xsl:if test="normalize-space(...) != ''"`.

## Upload to Business Central

Each format has its own master template in BC. Uploading a stylesheet replaces the
existing one; BC then offers to re-build the preview of all non-registered
documents, or it can be done per document later.

1. Upload the file **directly** as XML stylesheet of the template:
   `dist/cii-preview.xsl` on the CII template (XRechnung CII, Factur-X/ZUGFeRD),
   `dist/ubl-preview.xsl` on the UBL templates (XRechnung UBL, Peppol BIS 3).
   It is one self-contained file, so no zip is needed.
2. If BC asks for **Main Invoice** and **Main Cr. Memo** stylesheet, select
   the same file for both.

**Hard-coded step 2 on XRECH templates.** For every template whose code contains
`XRECH`, BC (`CDC Document.CreateDocumentHtml`) runs the selected main stylesheet
and then a second conversion with the fixed file name **`xrechnung-html.xsl`** from
the same upload, on the HTML of step 1. A single uploaded `.xsl` is used under any
file name, so step 2 runs our own file, which passes HTML through unchanged.
A **zip** must therefore always contain an `xrechnung-html.xsl`
(`src/package/xrechnung-html.xsl`, a passthrough). Without it step 2 fails and BC
keeps the old preview – this is what happened with the one-file zip on 2026-12-01.
Templates without `XRECH` in the code (Peppol, EHF, …) run only the main stylesheet;
`FACTURAE` templates run it on a cleaned XML.

## Customer changes (hooks)

Customers change the preview **only in the delivered `.xsl`**, section
**CUSTOMER HOOKS** at the top. There is no separate customer file: BC takes one
`.xsl` per template, and Option A (separate file in a zip) is not pursued
(`archive/option-a/`). Handout for customers and partners:
`docs/Customer-Guide-Customization.md` (English) and
`docs/Kundenanleitung-Anpassungen.md` (German). The two guides have the same
content: a change to one is always made in the other in the same commit.

Every section of the preview calls one hook; each hook contains a commented
example. Hook names are the same in both formats; the parameters differ
(CII: `$doc $agr $dlv $stl $sum $cur`, UBL: `$doc $sum $cur`) – see the comment at
the top of the CUSTOMER HOOKS section.

| Hook | Where it appears |
|---|---|
| `hook-css` | extra CSS rules |
| `hook-header-meta` | header fields (next to invoice date, currency …) |
| `hook-party` | inside each party box (`$role` = SellerTradeParty … in CII, AccountingSupplierParty … in UBL) |
| `hook-after-parties` | own section after the party boxes |
| `hook-totals` | extra tile in the totals bar |
| `hook-payment` | end of the payment box |
| `hook-before-lines` | own section before the line table |
| `hook-line-head` + `hook-line-cells` | extra column in the line table (always both) |
| `hook-line-description` | extra text below the item name |
| `hook-after-lines` | own section before the footer |

**New core version for a customer with changes:** copy everything between the
CUSTOMER HOOKS banner and the first CORE banner from the customer's file into the
new file. Internally the same can be done with
`python build.py --format cii --hooks <customer-hooks.xsl> --out <file>`; such
builds show "(kundenspezifisch)" next to the version in the footer and never
change `VERSION`. A file edited by hand shows the plain core version.

`tools/activate-hook-examples.py` switches all examples on (used by the tests) or
only some (`--only hook-line-head,hook-line-cells`); `examples/` and
`dist/examples/` hold the demo files of test plan section C.

## License

MIT – see `LICENSE`.
