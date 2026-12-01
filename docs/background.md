# Background – why the stylesheets look the way they do

Findings from the investigation phase (2026-11-30 / 12-01) that the design of
this repo is based on. The detailed working notes are kept outside the repo; this
file holds everything that still matters.

## 1. How Document Capture creates the preview

- Business Central does not transform the XML itself. Document Capture sends the
  e-invoice and the stylesheet of the template to a **conversion service** and
  stores the HTML it gets back (see README, "Where the conversion runs").
- **Stylesheet upload:** a template holds one uploaded stylesheet – a single file
  or a zip. For a zip, BC asks which file is the *Main Invoice* and which the
  *Main Cr. Memo* stylesheet; the file names are free. A single file is used
  under any name.
- **Step 2 on XRECH templates** (`CDC Document.CreateDocumentHtml`): if the
  template code contains `XRECH`, BC runs the selected main stylesheet and then a
  second conversion on its result with the **hard-coded** file name
  `xrechnung-html.xsl` from the same upload. `FACTURAE` templates run the main
  stylesheet on a cleaned XML; all other templates (Peppol, EHF, …) run only the
  main stylesheet.
- Each step is a separate call with its own temp folder; the HTML of step 1 is
  parsed again as the XML input of step 2. **Consequence:** every stylesheet must
  produce well-formed XML and pass HTML input through unchanged – then the same
  file works as step 1 and step 2.
- **Why a one-file zip once kept the old preview:** the zip did not contain
  `xrechnung-html.xsl`, step 2 failed and BC silently kept the previous HTML.
  A single uploaded `.xsl` does not have this problem. → Upload the `.xsl`.
- BC re-serializes the returned HTML (indented, `<meta></meta>`). Well-formed
  output without DOCTYPE survives this.
- **Updating a template:** uploading a stylesheet replaces the old one; BC offers
  to re-build the preview of all non-registered documents, or per document later.

## 2. The engine (measured)

A probe stylesheet that reports its own processor and tests language features was
run through the real templates (CII invoice and credit note, UBL invoice and
credit note, Peppol):

| Finding | Consequence |
|---|---|
| **Saxon HE 9.9.1.4 (.NET)**, not Saxon 11 | the test harness uses exactly this version (`tools/get-saxon.ps1`) |
| Inline functions (`function($x) {…}`) are a **compile error** in HE 9.9; `xsl:try` cannot catch it | a compile error means no preview at all |
| `xsl:evaluate` not available | – |
| Maps, arrays, `xsl:try`, `fn:transform`, `doc()`, `unparsed-text()` work; `xsl:import` from a zip sub folder works | would allow a multi-file design – but only for zips |
| A single uploaded file (e.g. the Peppol template) has **no file location**: `static-base-uri()` is empty | no `xsl:import`, `doc()`, `unparsed-text()` there → stylesheets must be self-contained |
| CII and UBL credit notes run through the same main stylesheet as invoices | one stylesheet per format, the preview tells them apart by type code |

## 3. Why XSLT 1.0

- **Portability:** a possible future route is to transform inside BC with .NET
  `XslCompiledTransform` (e.g. *XML DOM Management*, or the System App *XML
  Utilities*), which removes the dependency on a hosted service. That engine only
  supports XSLT 1.0 and has no file resolver.
- **Proof of concept:** the CII part of the previous XRechnung preview was ported
  to XSLT 1.0 and compared with the Saxon 9.9 output:

  | Sample | Size | XSLT 1.0 (.NET) | Visible text vs. Saxon |
  |---|---|---|---|
  | XRechnung CII | 17 KB | 135 ms | identical |
  | Peppol CII | 8 KB | 211 ms | identical |
  | Factur-X (two VAT rates per line) | 9 KB | 140 ms | identical |
  | XRechnung CII, 5,456 lines | 7.6 MB | 326 ms | identical (43,740 text items) |

  Compile time ≈ 0.5 s. A useful side effect: in XSLT 1.0 `number()` / `string()`
  take the first node, so documents with repeated values (Factur-X) cannot raise
  the type error that XSLT 2.0+ raises.
- **Rules that follow** (README, "Rules for the stylesheets"): XPath 1.0 only, no
  imports or `document()` in the delivered file, output well-formed without
  DOCTYPE, no self-closed non-void elements.

Open for the in-BC route: Document Capture would have to call an AL
transformation instead of the service (product change or an event a PTE can
subscribe to), and the AL API has to be checked in the target BC version.

## 4. One file per format, customer hooks inside

- `build.py` merges the customer hooks, the format core and the shared library
  into one `.xsl` per format, because single-file uploads and the in-BC route
  cannot load further files.
- A variant with the customer hooks in a separate file of a zip (**Option A**)
  worked in BC, but was not pursued: Business Central has no process for
  maintaining customer zip packages, and it would not work for single-file
  uploads or in BC. Details: `archive/option-a/`.
- Customers therefore edit the CUSTOMER HOOKS section of the delivered file; the
  guides in `docs/` explain how, and how to take over a new version.

## 5. Re-checking

If the conversion service is ever changed (e.g. a newer Saxon), the measurements
above should be repeated with a probe stylesheet. XSLT 1.0 stylesheets keep
working on any newer Saxon, so the preview itself is not at risk; only the test
harness would need the new version.
