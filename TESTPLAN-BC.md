# BC test plan – e-invoice previews (v1.0.8)

**Setup:**
- Upload `dist/cii-preview-de.xsl` **directly** to the **XRech-CII** template, and
  `dist/ubl-preview-de.xsl` to the **UBL** template(s): XRechnung UBL, Peppol BIS 3, EHF.
  Sections A–C use the German files; section D switches the language.
  If asked, select the file for both Main Invoice and Main Cr. Memo.
- No secondary stylesheet.
- Then import each file below as a **new** document and open the preview.

**Files:**
- Folder **T** = `dc-stylesheets\tests\cii\` (public CII examples)
- Folder **U** = `dc-stylesheets\tests\ubl\` (public UBL examples)
- Folder **L** = `dc-stylesheets\tests\example-xml\` (your local samples, not in git)

**Check on every file:**
- the preview appears
- tech-blue header, the German hint under the title and the German footer
- umlauts and the € sign shown correctly
- nothing turns bold or gets extra spacing across the page

## A – CII documents (this stylesheet)

| # | File | Folder | Format | Type | What to check | Expected | Result |
|---|---|---|---|---|---|---|---|
| A1 | `xrechnung.xml` | L | Peppol CII (XRechnung) | 380 | Compare with the preview from the old `XRECH-CII-clean` | Same content, new layout | |
| A2 | `622065D0-2802-4812-93F0-945F8CC63001.xml` | L | Peppol CII | 380 | Compare with the old preview | Same content | |
| A3 | `xrechnung-c24.xml` (7.6 MB) | L | Peppol CII, very large | 380 | **Time** until the preview shows (stopwatch); scrolling | Preview appears; note the seconds | |
| A4 | `kosit-01.01a-INVOICE_uncefact.xml` | T | XRechnung 3.0 CII | 380 | Simple standard invoice, SEPA transfer, payment terms | Title "Rechnung" | |
| A5 | `cii-creditnote-derived.xml` | T | XRechnung 3.0 CII | **381** | Credit note (derived from A4) | Title **"Gutschrift"** | |
| A6 | `kosit-01.18a-INVOICE_uncefact.xml` | T | XRechnung 3.0 CII | **384** | Corrected invoice, preceding invoice reference | Title **"Rechnungskorrektur"**, "Vorausgegangene Rechnung" shown | |
| A7 | `kosit-01.20a-INVOICE_uncefact.xml` | T | XRechnung 3.0 CII | **389** | Self-billing | Title **"Gutschriftsverfahren"** | |
| A8 | `kosit-01.01_comprehensive_test_uncefact.xml` | T | XRechnung 3.0 CII | 380 | All party boxes: payee, tax representative, ship-to; allowances and charges; VAT exempt (E) | All boxes filled, "Befreiungsgrund" shown | |
| A9 | `kosit-01.04_comprehensive_test_uncefact.xml` | T | XRechnung 3.0 CII | 380 | **Direct debit** (SEPA mandate) | Payment box shows "Lastschrift" and "Mandatsreferenz" | |
| A10 | `kosit-02.03a-INVOICE_uncefact.xml` | T | XRechnung 3.0 CII | 380 | **Prepaid amount** | Row "Vorauszahlung" in the totals, "Zahlbetrag" is reduced | |
| A11 | `kosit-02.05a-INVOICE_uncefact.xml` | T | XRechnung 3.0 CII | 380 | Many lines (23) with allowances and charges | Line table complete, totals correct | |
| A12 | `kosit-01.21a-INVOICE_uncefact.xml` | T | XRechnung 3.0 CII | 380 | **Reverse charge** (VAT AE) | VAT category AE with its reason | |
| A13 | `kosit-02.01a-cvd_INVOICE_uncefact.xml` | T | XRechnung CVD extension | 380 | Extension profile | Renders like normal XRechnung | |
| A14 | `kosit-04.05a-INVOICE_uncefact.xml` | T | XRechnung 3.0 **Extension** | 380 | Extension profile | Renders, no error | |
| A15 | `kosit-01.05_minimal_test_uncefact.xml` | T | XRechnung 3.0 CII, minimal | 380 | Few fields filled | Empty fields show "–", no broken layout | |
| A16 | `en16931-CII_example2.xml` | T | EN 16931 CII (not XRechnung) | 380 | **NOK** currency, all party boxes | Amounts shown with NOK | |
| A17 | `en16931-huf_example_cii.xml` | T | EN 16931 CII | 380 | **HUF** currency (no decimals) | Amounts readable | |
| A18 | `en16931-CII_business_example_02.xml` | T | **ZUGFeRD 1.0** comfort | 380 | Older ZUGFeRD context ID | Renders | |
| A19 | `en16931-CII-BR-CO-10-RoundingIssue.xml` | T | ZUGFeRD 1.0 comfort | 380 | Rounding, VAT zero rate (Z) | Totals as in the XML, no extra decimals | |
| A20 | `factur-x.xml` | L | **Factur-X** | 380 | Compare with the old preview | Same content | |
| A21 | `xrechnung.xml` | L | Peppol CII (XRechnung) | 380 | **New in v1.0.1:** payment terms `#SKONTO#TAGE=30#PROZENT=3.00#` | "Skonto: 3 % bei Zahlung innerhalb von 30 Tagen" | |

## B – UBL documents (`ubl-preview-de.xsl`)

| # | File | Folder | Format | Type | What to check | Expected | Result |
|---|---|---|---|---|---|---|---|
| B1 | `kosit-01.01a-INVOICE_ubl.xml` | U | XRechnung 3.0 UBL | 380 | Simple invoice; compare with A4 (same KoSIT case in CII) | Same content as A4, header says "XRechnung (UBL)" | |
| B2 | `kosit-01.01_comprehensive_test_ubl.xml` | U | XRechnung 3.0 UBL | 380 | All party boxes, allowances and charges, VAT exempt (E) | Like A8 | |
| B3 | `xrechnung-creditnote-derived.xml` | U | XRechnung 3.0 UBL **CreditNote** | **381** | UBL credit note | Title **"Gutschrift"**, lines shown | |
| B4 | `peppol-base-creditnote-correction.xml` | U | **Peppol BIS 3** CreditNote | 381 | Peppol template | Header "Peppol BIS 3 (UBL)", title "Gutschrift" | |
| B5 | `EN16931-ubl-creditnote1.xml` | U | EN 16931 UBL CreditNote | 381 | Non-XRechnung credit note | Renders | |
| B6 | `kosit-01.10a-INVOICE_ubl.xml` | U | XRechnung 3.0 UBL | 380 | Three Skonto lines | Three "Skonto: …" sentences | |
| B7 | `kosit-01.04_comprehensive_test_ubl.xml` | U | XRechnung 3.0 UBL | 380 | Direct debit | "Lastschrift" and "Mandatsreferenz" | |
| B8 | `kosit-01.18a-INVOICE_ubl.xml` | U | XRechnung 3.0 UBL | **384** | Corrected invoice | Title "Rechnungskorrektur" | |
| B9 | `kosit-04.01a-INVOICE_ubl.xml` | U | XRechnung **Extension** | 380 | Sub-lines (`SubInvoiceLine`) | Sub-lines below their line, Pos. starts with "↳" | |
| B10 | `kosit-02.05a-INVOICE_ubl.xml` | U | XRechnung 3.0 UBL | 380 | Many lines | Line table complete | |
| B11 | `Invoice_FR2612850.xml` | L | UBL, French CTC extended | 380 | DC picks the **EHF** template (seen 2026-12-01). Upload `ubl-preview-de.xsl` to the EHF template too | Header "E-Rechnung (UBL)", title "Rechnung FR2612850" | |
| B12 | *Optional:* a UBL file on the CII template (or CII on UBL) | – | – | – | Wrong format reaches the stylesheet | Message "Für dieses Dokument ist keine Vorschau verfügbar (erwartet: …)", no error | |

## C – Customer extensions (hooks)

A customer (or partner) adds fields to the preview by editing only the section
**CUSTOMER HOOKS** at the top of the delivered `.xsl`. Every hook contains a
commented example. To switch one on, delete the line that starts with
`<!-- Example:` and the matching `-->` below the code, then save and upload.

Test as a customer would: start from a copy of `dist/cii-preview-de.xsl`
(or `dist/ubl-preview-de.xsl`), edit it in a text editor, upload it to the template
and re-build the preview of the test document. Reference results with these
examples switched on: `dist/examples/cii-preview-demo.xsl` and
`dist/examples/ubl-preview-demo.xsl` (upload them if you only want to see the result).

| # | Change in CUSTOMER HOOKS | Test file | Expected | Result |
|---|---|---|---|---|
| C1 | **Extra column:** switch on the examples in `hook-line-head` **and** `hook-line-cells` (always both) | A8 (CII) | New last column "Käufer-Art.-Nr." in the line table; line 1 shows 5034 | |
| C2 | **Extra header field:** switch on the example in `hook-header-meta` | A8 (CII) | "Bestellnummer 65002278" next to the invoice date | |
| C3 | **Extra text below the item:** switch on the example in `hook-line-description` | A8 (CII) | "Ursprungsland: DE" below the item name of line 1 | |
| C4 | C1–C3 in `ubl-preview-de.xsl` | B2 (UBL) | Same three changes as in C1–C3 | |
| C5 | **Customer mistake:** in `hook-line-cells`, delete one closing tag (e.g. `</td>`) and upload | A8 | Note what BC does: upload refused, error message in the preview, or no preview. This is what a customer sees after a typo | |
| C6 | **Only one half of a column:** switch on `hook-line-head` but not `hook-line-cells` | A8 | Header has one column more than the rows: table still readable, last header cell without values | |
| C7 | Upload the standard `cii-preview-de.xsl` again and re-build the preview | A8 | Standard preview without the extra fields | |

## D – Languages and attachments (new in v1.0.8)

Upload the file of the language to the template, re-build the preview of the
test document, then switch back to German (D7).

| # | Upload | Test file | Expected | Result |
|---|---|---|---|---|
| D1 | `cii-preview-en.xsl` (CII template) | A8 | English labels ("Invoice date", "Net amount", "Invoice lines"); amounts `10,781.25 EUR`; dates `13/04/2018`; footer "Preview version 1.0.8" | |
| D2 | `cii-preview-fr.xsl` | A8 | French labels ("Date de facture", "Montant HT"); amounts `10 781,25 EUR`; dates `13/04/2018`; colon with space ("Échéance : …") | |
| D3 | `cii-preview-nl.xsl` | A8 | Dutch labels ("Factuurdatum", "Nettobedrag"); amounts `10.781,25 EUR`; dates `13-04-2018` | |
| D4 | `ubl-preview-en.xsl` (UBL template) | B3 | Title "Credit note", header "XRechnung (UBL)" | |
| D5 | `cii-preview-de.xsl` | A8 | Section **Anlagen (2)** before the line table: `01_15_Anhang_01.pdf` and `01_15_Anhang_02.pdf`, `application/pdf`, `147 KB`, each with "Externer Link: https://xeinkauf.de/xrechnung/" | |
| D6 | `ubl-preview-de.xsl` | B2 | Same **Anlagen (2)** list as D5 | |
| D7 | `cii-preview-de.xsl` / `ubl-preview-de.xsl` again | A8 | German preview as before (plus the attachments section) | |

**Please send back:**
- the HTML from BC (`D0000xx.html`) for D1–D6 and any case that fails
- for C5: a screenshot or the exact error text
- the time measured for A3
