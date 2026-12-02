<?xml version="1.0" encoding="UTF-8"?>
<!--
  ============================================================================
  CUSTOMER HOOKS - UBL preview (XRechnung UBL, Peppol BIS Billing 3)
  ============================================================================
  This is the only part you should change. Every section of the preview calls
  one of the templates below. They are empty by default; each one contains a
  commented example. To switch an example on, delete the line that starts with
  "<!- - Example:" and the line "- ->" below the code (written here with a space
  so this comment stays valid). Keep a copy of the original file.

  Rules (the preview must run in XSLT 1.0):
  - Use XPath 1.0 only: no if-then-else, no tokenize(), no xsl:function.
  - Prefix UBL elements with cac: / cbc: as in the examples.
  - Keep every element you open closed again (the output is XML).
  - Test first: upload to a test company, re-build the preview of a few
    documents and check them before using the file in production.
  - On a new version of this file, copy everything between "CUSTOMER HOOKS -
    START" and "CUSTOMER HOOKS - END" from your old file into the new one.
  Guide: docs/Customer-Guide-Customization.md (English),
  docs/Kundenanleitung-Anpassungen.md (German)

  Parameters available in the document-level hooks:
    $doc  the document: Invoice or CreditNote (number, dates, parties, notes ...)
    $sum  cac:LegalMonetaryTotal                     (totals)
    $cur  document currency code (text)
  Line hooks run in the context of cac:InvoiceLine / cac:CreditNoteLine.
  hook-party runs in the context of the party (cac:Party, cac:PayeeParty,
  cac:TaxRepresentativeParty, cac:DeliveryParty).
  ============================================================================
-->
<xsl:stylesheet version="1.0"
  xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
  xmlns:inv="urn:oasis:names:specification:ubl:schema:xsd:Invoice-2"
  xmlns:cn="urn:oasis:names:specification:ubl:schema:xsd:CreditNote-2"
  xmlns:cac="urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2"
  xmlns:cbc="urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2"
  exclude-result-prefixes="inv cn cac cbc">

  <!-- Extra CSS rules. Example: highlight the line table header in light grey. -->
  <xsl:template name="hook-css">
    <!--
    <style>th{background:#eef1f6}</style>
    -->
  </xsl:template>

  <!-- Header: extra fields next to invoice date, currency, buyer reference. -->
  <xsl:template name="hook-header-meta">
    <xsl:param name="doc"/><xsl:param name="sum"/><xsl:param name="cur"/>
    <!-- Example: order number of the buyer -->
    <xsl:if test="normalize-space($doc/cac:OrderReference/cbc:ID) != ''">
      <xsl:call-template name="meta">
        <xsl:with-param name="label">[[order-no]]</xsl:with-param>
        <xsl:with-param name="value" select="string($doc/cac:OrderReference/cbc:ID)"/>
      </xsl:call-template>
    </xsl:if>
    
  </xsl:template>

  <!-- Inside each party box. $role = AccountingSupplierParty, AccountingCustomerParty,
       PayeeParty, TaxRepresentativeParty or Delivery. -->
  <xsl:template name="hook-party">
    <xsl:param name="role"/>
    <!-- Example: legal form, only in the seller box
    <xsl:if test="$role = 'AccountingSupplierParty' and normalize-space(cac:PartyLegalEntity/cbc:CompanyLegalForm) != ''">
      <p><small>[[legal-form]][[:]]</small><xsl:value-of select="cac:PartyLegalEntity/cbc:CompanyLegalForm"/></p>
    </xsl:if>
    -->
  </xsl:template>

  <!-- After the party boxes: a full-width section of your own. -->
  <xsl:template name="hook-after-parties">
    <xsl:param name="doc"/><xsl:param name="sum"/><xsl:param name="cur"/>
    <!-- Example: delivery date as own box
    <xsl:if test="normalize-space($doc/cac:Delivery/cbc:ActualDeliveryDate) != ''">
      <div class="box"><h2>[[delivery]]</h2>
        <p><xsl:call-template name="date"><xsl:with-param name="d" select="$doc/cac:Delivery/cbc:ActualDeliveryDate"/></xsl:call-template></p>
      </div>
    </xsl:if>
    -->
  </xsl:template>

  <!-- Totals bar: an extra tile next to net, VAT, gross, amount due. -->
  <xsl:template name="hook-totals">
    <xsl:param name="doc"/><xsl:param name="sum"/><xsl:param name="cur"/>
    <!-- Example: prepaid amount
    <xsl:if test="$sum/cbc:PrepaidAmount">
      <div><small>[[prepaid]]</small><strong><xsl:call-template name="amt"><xsl:with-param name="v" select="$sum/cbc:PrepaidAmount"/></xsl:call-template><xsl:value-of select="concat(' ', $cur)"/></strong></div>
    </xsl:if>
    -->
  </xsl:template>

  <!-- End of the payment terms box. -->
  <xsl:template name="hook-payment">
    <xsl:param name="doc"/><xsl:param name="sum"/><xsl:param name="cur"/>
    <!-- Example: payee name
    <xsl:if test="normalize-space($doc/cac:PayeeParty/cac:PartyName/cbc:Name) != ''">
      <p><small>[[payee]][[:]]</small><xsl:value-of select="$doc/cac:PayeeParty/cac:PartyName/cbc:Name"/></p>
    </xsl:if>
    -->
  </xsl:template>

  <!-- Before the invoice line table: a full-width section of your own. -->
  <xsl:template name="hook-before-lines">
    <xsl:param name="doc"/><xsl:param name="sum"/><xsl:param name="cur"/>
    <!-- Example: project reference
    <xsl:if test="normalize-space($doc/cac:ProjectReference/cbc:ID) != ''">
      <div class="box"><h2>[[project]]</h2><p><xsl:value-of select="$doc/cac:ProjectReference/cbc:ID"/></p></div>
    </xsl:if>
    -->
  </xsl:template>

  <!-- Invoice lines: extra column header. Must match hook-line-cells (same number of columns). -->
  <xsl:template name="hook-line-head">
    <!-- Example: buyer's item number -->
    <th class="l">[[buyer-item-no]]</th>
    
  </xsl:template>

  <!-- Invoice lines: extra column cell, one per line. Context: the invoice line. -->
  <xsl:template name="hook-line-cells">
    <!-- Example: buyer's item number -->
    <td class="l"><xsl:value-of select="cac:Item/cac:BuyersItemIdentification/cbc:ID"/></td>
    
  </xsl:template>

  <!-- Invoice lines: extra small text below the item name. Context: the invoice line. -->
  <xsl:template name="hook-line-description">
    <!-- Example: country of origin -->
    <xsl:if test="normalize-space(cac:Item/cac:OriginCountry/cbc:IdentificationCode) != ''">
      <small>[[origin-country]][[:]]<xsl:value-of select="cac:Item/cac:OriginCountry/cbc:IdentificationCode"/></small>
    </xsl:if>
    
  </xsl:template>

  <!-- After the invoice line table, before the footer. -->
  <xsl:template name="hook-after-lines">
    <xsl:param name="doc"/><xsl:param name="sum"/><xsl:param name="cur"/>
    <!-- Example: number of invoice lines with an allowance
    <div class="box"><p><small>[[lines-with-allowance]][[:]]</small><xsl:value-of select="count($doc/cac:InvoiceLine[cac:AllowanceCharge] | $doc/cac:CreditNoteLine[cac:AllowanceCharge])"/></p></div>
    -->
  </xsl:template>

</xsl:stylesheet>
