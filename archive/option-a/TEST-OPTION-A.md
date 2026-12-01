# Option A test – customer hooks as a separate file in the zip

**Result 2026-12-01: all four steps OK in BC (XRech-CII template, v1.0.4).**

Each zip contains three files:

| File | Content |
|---|---|
| `cii-preview.xsl` | Core (v1.0.4) – loads `customer-hooks.xsl` with `<xsl:include>`. **Select this file** at upload |
| `customer-hooks.xsl` | The only file a customer edits |
| `xrechnung-html.xsl` | Passthrough, copies the HTML unchanged. Needed because BC always runs this file name as step 2 on templates whose code contains `XRECH` |

| Zip | customer-hooks.xsl |
|---|---|
| `cii-option-a-standard.zip` | All hooks empty, examples commented out (as delivered) |
| `cii-option-a-custom.zip` | Red colour (`hook-css`), "Bestellnummer" in the header (`hook-header-meta`), column "Käufer-Art.-Nr." (`hook-line-head` + `hook-line-cells`) |

## Why the first attempt failed (2026-12-01)

`CDC Document.CreateDocumentHtml` in BC: for templates whose code contains
`XRECH`, it runs the selected main stylesheet and then, on its result, a second
conversion with the **hard-coded** file name `xrechnung-html.xsl` from the same
upload. The first zip had no such file, so step 2 failed and the old preview was
kept – the same thing that happened this morning with the one-file zip. A single
uploaded `.xsl` works because it is used under every file name, so step 2 runs
our own file, which passes HTML through.

Checked locally with this exact chain (Saxon 9.9): without `xrechnung-html.xsl`
step 2 fails; with it the standard zip gives the same preview as
`dist/cii-preview.xsl` for all 61 CII test files.

## Steps in BC (XRech-CII template)

| # | Step | Expected | Result |
|---|---|---|---|
| 1 | Upload `cii-option-a-standard.zip`. For Main Invoice **and** Main Cr. Memo select **`cii-preview.xsl`**. Re-build the previews | Preview exactly as today: blue, footer "Vorschau-Version 1.0.4" | OK (2026-12-01) |
| 2 | Open A8 (`kosit-01.01_comprehensive_test_uncefact.xml`) and A21 (`xrechnung.xml`) | Same as with the single `cii-preview.xsl` | OK |
| 3 | Upload `cii-option-a-custom.zip`, select `cii-preview.xsl` again, re-build the preview of A8 | Title, headings and top bar **red**; header field "Bestellnummer 65002278"; last column "Käufer-Art.-Nr.", line 1 shows 5034 | OK |
| 4 | Upload `cii-option-a-standard.zip` again, re-build the preview of A8 | Blue again, no extra column | OK |

The zips in `debug/` are no longer needed.
