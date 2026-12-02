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
e-invoice and the stylesheet to the conversion service in **Continia Online** and
stores the HTML it gets back as a blob with the document record:

```mermaid
flowchart LR
  XML["E-invoice XML<br/>arrives in DC"] --> TPL{"DC template<br/>by format"}
  TPL -->|"XRECH-CII, Factur-X"| SC["cii-preview-‹lang›.xsl"]
  TPL -->|"XRechnung UBL, Peppol, EHF"| SU["ubl-preview-‹lang›.xsl"]
  SC --> SVC
  SU --> SVC
  subgraph SVC["Continia Online – conversion service"]
    direction TB
    S1["Step 1: XML → HTML<br/>Saxon HE 9.9 · XSLT 1.0"]
    S2["Step 2, XRECH templates only:<br/>same file again<br/>HTML passed through unchanged"]
    S1 -.-> S2
  end
  SVC --> HTML["HTML stored as blob<br/>with the document record"] --> VIEW["Preview in<br/>Business Central"]
```

| Route | Conversion | Engine |
|---|---|---|
| **Document Capture (today)** | **Continia Online** (Continia's cloud services); the internals are not documented for us | **Saxon HE 9.9.1.4 (.NET)** – measured with a probe stylesheet that reports its own processor (2026-11-30/12-01) |
| Possible future route | inside BC via AL (.NET `XslCompiledTransform`, e.g. *XML DOM Management*) – no service at all | XSLT 1.0 only |

The stylesheets are therefore written in **XSLT 1.0** and tested on both engines:

| Engine | Stands for | Mirror in this repo |
|---|---|---|
| Saxon HE 9.9.1.4 (.NET) | the DC conversion service in Continia Online | `tools/DcEngines.ps1` → `Invoke-DcSaxonStep` |
| .NET `XslCompiledTransform` | the possible in-BC route | `tools/DcEngines.ps1` → `Invoke-DcXslt10` |

Should Continia Online ever change its Saxon version, the probe is the way to
find out; XSLT 1.0 stylesheets keep working on any newer Saxon.

Background and measurements – how BC calls the stylesheets, the measured engine,
why XSLT 1.0, why one file: [docs/background.md](docs/background.md).

## Formats

| Format | Output | Status |
|---|---|---|
| CII (XRechnung CII, Factur-X, ZUGFeRD) | `dist/cii-preview-‹lang›.xsl` | ready, tested in BC |
| UBL (XRechnung UBL, Peppol BIS 3, EHF; Invoice and CreditNote, also in an SBDH envelope) | `dist/ubl-preview-‹lang›.xsl` | ready, tested in BC |

**Languages:** every format is built in German (`de`), English (`en`), French (`fr`)
and Dutch (`nl`) – e.g. `cii-preview-en.xsl`. Texts, number format (1.234,50 /
1,234.50 / 1 234,50) and date format (31.12.2026 / 31/12/2026 / 31-12-2026) follow
the language. The language is fixed per file, i.e. per DC template; Document
Capture passes no parameters to the stylesheet, so it cannot follow the BC user.

**Attachments:** supporting documents of the invoice (embedded files and external
links) are listed in their own section with file name, type and size. The
files themselves are not shown or downloadable in the preview.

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
| 1.0.8 | Preview in German, English, French and Dutch: one file per format and language (`<format>-preview-<lang>.xsl`, texts in `src/i18n/texts.tsv`); new section listing the attachments (file name, type, size, external link) |

## Structure

```
src/core/common.xsl     shared library: output, CSS (Continia colours), helpers, code lists
src/core/cii.xsl        CII rendering, calls a hook in every section
src/core/ubl.xsl        UBL rendering (Invoice + CreditNote), same layout and hooks
src/hooks/<format>-hooks.xsl customer hooks: empty templates with commented examples
src/i18n/texts.tsv      all texts of the preview: one row per key, columns de / en / fr / nl
build.py                merges hooks + core + common and inserts the texts:
                        dist/<format>-preview-<lang>.xsl (2 formats x 4 languages)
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

How one stylesheet per format is built from the shared base:

```mermaid
flowchart LR
  subgraph SRC["src/ (source, edited by us)"]
    direction TB
    COMMON["core/common.xsl<br/><b>shared base</b><br/>output settings · CSS (Continia colours)<br/>helpers: amount, date, Skonto<br/>code lists: VAT, payment means, units<br/>hint and footer texts"]
    CII["core/cii.xsl<br/><b>CII layout</b><br/>XRechnung CII · Factur-X · ZUGFeRD"]
    UBL["core/ubl.xsl<br/><b>UBL layout</b><br/>XRechnung UBL · Peppol · EHF"]
    HC["hooks/cii-hooks.xsl<br/>10 empty hooks + examples"]
    HU["hooks/ubl-hooks.xsl<br/>10 empty hooks + examples"]
  end

  TEXTS["i18n/texts.tsv<br/><b>texts</b> de · en · fr · nl<br/>number and date format"]
  BUILD{{"build.py<br/>merge into one file<br/>per format and language<br/>+ version (VERSION)"}}

  subgraph DIST["dist/ (delivered, one file each)"]
    direction TB
    OC["<b>cii-preview-de/en/fr/nl.xsl</b><br/>① CUSTOMER HOOKS<br/>② CII layout<br/>③ shared base"]
    OU["<b>ubl-preview-de/en/fr/nl.xsl</b><br/>① CUSTOMER HOOKS<br/>② UBL layout<br/>③ shared base"]
  end

  TEXTS --> BUILD
  HC --> BUILD
  CII --> BUILD
  COMMON --> BUILD
  HU --> BUILD
  UBL --> BUILD
  BUILD --> OC
  BUILD --> OU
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
   the 8 stylesheets (`cii-preview-<lang>.xsl`, `ubl-preview-<lang>.xsl`) and both
   customer guides attached; the
   release text is the row of the version table below.

So a new version is published by: change `src/`, run `python build.py` (bumps the
Hotfix), add the row to the version table, commit, push to `main`.

```mermaid
flowchart LR
  E["Change in src/"] --> B["python build.py<br/>bumps 1.0.X"] --> T["run-tests.ps1<br/>Saxon 9.9 + .NET<br/>all test invoices"]
  T --> P["commit + push<br/>to main"]
  P --> CI
  subgraph CI["GitHub Actions"]
    direction TB
    C1["build: version<br/>bump committed?"] --> C2["tests in<br/>both engines"] --> C3["release v1.0.X<br/>if new"]
  end
  CI --> R["GitHub Release<br/>2 stylesheets + 2 guides"]
  R --> BC["Import the updated<br/>stylesheets to the DC<br/>master templates in BC"]
```

## Rules for the stylesheets

- XSLT/XPath **1.0** only: no `if-then-else`, `tokenize()`, `xsl:function`, `xsl:try`,
  inline functions, `xsl:evaluate`.
- No `xsl:import` / `xsl:include` / `document()` in the delivered file (Peppol and the
  in-BC route cannot resolve files) – `build.py` merges everything into one file.
- Output is well-formed XML without DOCTYPE, so the file also works as step 1 of a
  two-step template; HTML input (a previous step) is passed through unchanged.
- No visible text directly in the XSL: write `[[key]]` and add the key with all four
  languages to `src/i18n/texts.tsv` (no straight quotes; use ’). The build fails
  on unknown keys or missing translations; the tests fail on German labels in
  other languages.
- Never output an element that can be empty except `td`/`th`: guard it with
  `xsl:if test="normalize-space(...) != ''"`.

## Upload to Business Central

Each format has its own master template in BC. Uploading a stylesheet replaces the
existing one; BC then offers to re-build the preview of all non-registered
documents, or it can be done per document later.

1. Upload the file **directly** as XML stylesheet of the template:
   `dist/cii-preview-<lang>.xsl` on the CII template (XRechnung CII, Factur-X/ZUGFeRD),
   `dist/ubl-preview-<lang>.xsl` on the UBL templates (XRechnung UBL, Peppol BIS 3, EHF),
   in the language the users should see.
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

```mermaid
flowchart LR
  D["Download<br/>*-preview-‹lang›.xsl<br/>from the release"] --> ED["Edit only<br/>CUSTOMER HOOKS<br/>e.g. switch on<br/>an example"]
  ED --> TEST["Test company:<br/>upload, re-build<br/>previews, check"]
  TEST -->|"error"| ED
  TEST -->|"OK"| PROD["Production:<br/>upload<br/>footer shows<br/>Vorschau-Version"]
  PROD -.->|"new version<br/>from Continia"| COPY["Copy own<br/>CUSTOMER HOOKS<br/>into the new file"]
  COPY --> TEST
```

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
`python build.py --format cii --lang de --hooks <customer-hooks.xsl> --out <file>`; such
builds show "(kundenspezifisch)" next to the version in the footer and never
change `VERSION`. A file edited by hand shows the plain core version.

`tools/activate-hook-examples.py` switches all examples on (used by the tests) or
only some (`--only hook-line-head,hook-line-cells`); `examples/` and
`dist/examples/` hold the demo files of test plan section C.

## License

MIT – see `LICENSE`.
