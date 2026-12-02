# Customizing the e-invoice preview – guide for customers and partners

*Deutsche Fassung: [Kundenanleitung-Anpassungen.md](Kundenanleitung-Anpassungen.md)*

This guide explains how to add your own fields to the HTML preview of e-invoices
in Continia Document Capture, for example an extra column in the line table or a
field in the header. The preview itself is in German; labels are quoted below as
they appear on screen in the English file (`*-preview-en.xsl`).

| File | Formats | Document Capture template |
|---|---|---|
| `cii-preview-‹lang›.xsl` | XRechnung (CII), Factur-X, ZUGFeRD | CII template (e.g. XRECH-CII) |
| `ubl-preview-‹lang›.xsl` | XRechnung (UBL), Peppol BIS 3, EHF | UBL, Peppol and EHF templates |

‹lang› is the language of the preview: `de` German, `en` English, `fr` French,
`nl` Dutch. Texts, numbers (1,234.50) and dates (31/12/2026) follow the language.
The language is chosen per template by uploading the file of that language; it
cannot differ per Business Central user.

## In short

- Change **only** the section between `CUSTOMER HOOKS (edit here) - START` and
  `CUSTOMER HOOKS - END` at the top of the file. Everything below is the Continia
  standard and is replaced with every update.
- Every section of the preview has its own extension point ("hook"). Each hook
  contains a commented-out example that you can switch on or adapt.
- Test every change in a test environment first.
- Keep the original file and your changed file.

## Step by step: switching an example on

Example: an extra column "Buyer item no." in the line table.

1. Copy `cii-preview-en.xsl` (or the file of your language) and open the copy in a text editor
   (e.g. Visual Studio Code or Notepad++, **not** Word).
2. Search for `hook-line-head`. The hook looks like this:

   ```xml
   <xsl:template name="hook-line-head">
     <!-- Example: buyer's item number
     <th class="l">Buyer item no.</th>
     -->
   </xsl:template>
   ```

3. Delete the line that starts with `<!-- Example:` and the line `-->`:

   ```xml
   <xsl:template name="hook-line-head">
     <th class="l">Buyer item no.</th>
   </xsl:template>
   ```

4. Do the same in `hook-line-cells`. A new column **always needs both** hooks: the
   header (`hook-line-head`) and the value per line (`hook-line-cells`).
5. Save the file (encoding UTF-8).
6. Upload the file in Business Central as the XML stylesheet of the template. If
   BC asks for the stylesheet for invoices and credit memos, select the same file
   both times.
7. Re-build the preview of the existing documents (all or single ones) and check
   the result.

## The hooks

| Hook | Where the change appears | Example in the file |
|---|---|---|
| `hook-css` | your own formatting (CSS) | background of the table headers |
| `hook-header-meta` | header, next to invoice date, currency … | order number ("Bestellnummer") |
| `hook-party` | inside every address box (seller, buyer …) | department (CII) or legal form (UBL) |
| `hook-after-parties` | own section after the address boxes | delivery date |
| `hook-totals` | extra tile in the totals bar | prepaid amount |
| `hook-payment` | end of the payment box | payee |
| `hook-before-lines` | own section before the line table | project |
| `hook-line-head` + `hook-line-cells` | extra column in the line table | buyer's item number |
| `hook-line-description` | extra text below the item name | country of origin |
| `hook-after-lines` | own section at the end | number of lines with an allowance |

## Your own fields

The examples show the pattern. For your own field, replace the path to the XML
element and the label. Common fields:

| Field | CII (`cii-preview-‹lang›.xsl`) | UBL (`ubl-preview-‹lang›.xsl`) |
|---|---|---|
| Order number | `$agr/ram:BuyerOrderReferencedDocument/ram:IssuerAssignedID` | `$doc/cac:OrderReference/cbc:ID` |
| Project | `$agr/ram:SpecifiedProcuringProject/ram:ID` | `$doc/cac:ProjectReference/cbc:ID` |
| Delivery date | `$dlv/ram:ActualDeliverySupplyChainEvent/ram:OccurrenceDateTime/udt:DateTimeString` | `$doc/cac:Delivery/cbc:ActualDeliveryDate` |
| Buyer's item number (per line) | `ram:SpecifiedTradeProduct/ram:BuyerAssignedID` | `cac:Item/cac:BuyersItemIdentification/cbc:ID` |
| Country of origin (per line) | `ram:SpecifiedTradeProduct/ram:OriginTradeCountry/ram:ID` | `cac:Item/cac:OriginCountry/cbc:IdentificationCode` |

Helper templates you can use in the hooks:

| Call | Result |
|---|---|
| `<xsl:call-template name="meta">` with `label` and `value` | header field like "Invoice date" |
| `<xsl:call-template name="amt">` with `v` | amount in the number format of the file's language |
| `<xsl:call-template name="date">` with `d` | date in the date format of the file's language |

Labels you write yourself appear exactly as written – write them in the language
of the file.

## Rules

- **XSLT 1.0 only.** Not allowed are e.g. `if … then … else`, `tokenize()`,
  `xsl:function`.
- **Close every element you open.** `<td>` needs `</td>`. A missing end tag makes
  the whole file invalid.
- **Avoid empty elements.** Output elements like `<b>` or `<p>` only when there is
  a value: `<xsl:if test="normalize-space(...) != ''"> … </xsl:if>`.
  An empty table cell (`<td>`) is fine.
- **Use the prefixes as in the examples:** CII `ram:` / `rsm:` / `udt:`,
  UBL `cac:` / `cbc:`.

## If something does not work

- **No new preview or an error message:** usually the file contains a typo, e.g. a
  missing end tag or an `<!--` that was not deleted completely. Open the file in a
  browser (Edge, Chrome): if it is invalid, the browser shows the line of the error.
- **Columns shifted:** `hook-line-head` and `hook-line-cells` must produce the same
  number of columns.
- **Back to the standard:** upload the unchanged original file again and re-build
  the preview.

## Taking over a new version from Continia

The version is shown in small print at the bottom of every preview
("Preview version 1.0.8") and in the comment at the top of the file.

1. Open your previous, customized file and the new file from Continia **in the same
   language**.
2. In your old file, copy everything between `CUSTOMER HOOKS (edit here) - START`
   and `CUSTOMER HOOKS - END`.
3. Replace the same section in the new file with it.
4. Save, check in the test environment, then upload to production.

## Support

When you contact us, please always state the preview version and the format
(e.g. "XRechnung (UBL), Preview version 1.0.8, English") and, if possible, attach the XML
invoice and your changed `.xsl` file.
