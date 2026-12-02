<?xml version="1.0" encoding="UTF-8"?>
<!--
  ============================================================================
  CUSTOMER HOOKS - CII preview (XRechnung CII, Factur-X, ZUGFeRD)
  ============================================================================
  This is the only part you should change. Every section of the preview calls
  one of the templates below. They are empty by default; each one contains a
  commented example. To switch an example on, delete the line that starts with
  "<!- - Example:" and the line "- ->" below the code (written here with a space
  so this comment stays valid). Keep a copy of the original file.

  Rules (the preview must run in XSLT 1.0):
  - Use XPath 1.0 only: no if-then-else, no tokenize(), no xsl:function.
  - Prefix CII elements with ram: / rsm: / udt: as in the examples.
  - Keep every element you open closed again (the output is XML).
  - Test first: upload to a test company, re-build the preview of a few
    documents and check them before using the file in production.
  - On a new version of this file, copy everything between "CUSTOMER HOOKS -
    START" and "CUSTOMER HOOKS - END" from your old file into the new one.
  Guide: docs/Customer-Guide-Customization.md (English),
  docs/Kundenanleitung-Anpassungen.md (German)

  Parameters available in the document-level hooks:
    $doc  rsm:ExchangedDocument                      (number, date, notes)
    $agr  ram:ApplicableHeaderTradeAgreement         (seller, buyer, order refs)
    $dlv  ram:ApplicableHeaderTradeDelivery          (delivery, ship-to)
    $stl  ram:ApplicableHeaderTradeSettlement        (payment, VAT, totals)
    $sum  ram:SpecifiedTradeSettlementHeaderMonetarySummation
    $cur  invoice currency code (text)
  Line hooks run in the context of ram:IncludedSupplyChainTradeLineItem.
  ============================================================================
-->
<xsl:stylesheet version="1.0"
  xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
  xmlns:rsm="urn:un:unece:uncefact:data:standard:CrossIndustryInvoice:100"
  xmlns:ram="urn:un:unece:uncefact:data:standard:ReusableAggregateBusinessInformationEntity:100"
  xmlns:udt="urn:un:unece:uncefact:data:standard:UnqualifiedDataType:100"
  xmlns:qdt="urn:un:unece:uncefact:data:standard:QualifiedDataType:100"
  exclude-result-prefixes="rsm ram udt qdt">

  <!-- Extra CSS rules. Example: highlight the line table header in light grey. -->
  <xsl:template name="hook-css">
    <!--
    <style>th{background:#eef1f6}</style>
    -->
  </xsl:template>

  <!-- Header: extra fields next to invoice date, currency, buyer reference. -->
  <xsl:template name="hook-header-meta">
    <xsl:param name="doc"/><xsl:param name="agr"/><xsl:param name="dlv"/><xsl:param name="stl"/><xsl:param name="sum"/><xsl:param name="cur"/>
    <!-- Example: order number of the buyer -->
    <xsl:if test="normalize-space($agr/ram:BuyerOrderReferencedDocument/ram:IssuerAssignedID) != ''">
      <xsl:call-template name="meta">
        <xsl:with-param name="label">[[order-no]]</xsl:with-param>
        <xsl:with-param name="value" select="string($agr/ram:BuyerOrderReferencedDocument/ram:IssuerAssignedID)"/>
      </xsl:call-template>
    </xsl:if>
    
  </xsl:template>

  <!-- Inside each party box (seller, buyer, payee, tax representative, ship-to).
       $role = element name, e.g. SellerTradeParty, BuyerTradeParty. -->
  <xsl:template name="hook-party">
    <xsl:param name="role"/>
    <!-- Example: department of the contact person, only in the buyer box
    <xsl:if test="$role = 'BuyerTradeParty' and normalize-space(ram:DefinedTradeContact/ram:DepartmentName) != ''">
      <p><small>[[department]][[:]]</small><xsl:value-of select="ram:DefinedTradeContact/ram:DepartmentName"/></p>
    </xsl:if>
    -->
  </xsl:template>

  <!-- After the party boxes: a full-width section of your own. -->
  <xsl:template name="hook-after-parties">
    <xsl:param name="doc"/><xsl:param name="agr"/><xsl:param name="dlv"/><xsl:param name="stl"/><xsl:param name="sum"/><xsl:param name="cur"/>
    <!-- Example: delivery date of the ship-to event as own box
    <xsl:if test="$dlv/ram:ActualDeliverySupplyChainEvent">
      <div class="box"><h2>[[delivery]]</h2>
        <p><xsl:call-template name="date"><xsl:with-param name="d" select="$dlv/ram:ActualDeliverySupplyChainEvent/ram:OccurrenceDateTime/udt:DateTimeString"/></xsl:call-template></p>
      </div>
    </xsl:if>
    -->
  </xsl:template>

  <!-- Totals bar: an extra tile next to net, VAT, gross, amount due. -->
  <xsl:template name="hook-totals">
    <xsl:param name="doc"/><xsl:param name="agr"/><xsl:param name="dlv"/><xsl:param name="stl"/><xsl:param name="sum"/><xsl:param name="cur"/>
    <!-- Example: prepaid amount
    <xsl:if test="$sum/ram:TotalPrepaidAmount">
      <div><small>[[prepaid]]</small><strong><xsl:call-template name="amt"><xsl:with-param name="v" select="$sum/ram:TotalPrepaidAmount"/></xsl:call-template><xsl:value-of select="concat(' ', $cur)"/></strong></div>
    </xsl:if>
    -->
  </xsl:template>

  <!-- End of the payment terms box. -->
  <xsl:template name="hook-payment">
    <xsl:param name="doc"/><xsl:param name="agr"/><xsl:param name="dlv"/><xsl:param name="stl"/><xsl:param name="sum"/><xsl:param name="cur"/>
    <!-- Example: payee name from the payment means
    <xsl:if test="normalize-space($stl/ram:PayeeTradeParty/ram:Name) != ''">
      <p><small>[[payee]][[:]]</small><xsl:value-of select="$stl/ram:PayeeTradeParty/ram:Name"/></p>
    </xsl:if>
    -->
  </xsl:template>

  <!-- Before the invoice line table: a full-width section of your own. -->
  <xsl:template name="hook-before-lines">
    <xsl:param name="doc"/><xsl:param name="agr"/><xsl:param name="dlv"/><xsl:param name="stl"/><xsl:param name="sum"/><xsl:param name="cur"/>
    <!-- Example: project reference
    <xsl:if test="$agr/ram:SpecifiedProcuringProject">
      <div class="box"><h2>[[project]]</h2><p><xsl:value-of select="$agr/ram:SpecifiedProcuringProject/ram:ID"/> · <xsl:value-of select="$agr/ram:SpecifiedProcuringProject/ram:Name"/></p></div>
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
    <td class="l"><xsl:value-of select="ram:SpecifiedTradeProduct/ram:BuyerAssignedID"/></td>
    
  </xsl:template>

  <!-- Invoice lines: extra small text below the item name. Context: the invoice line. -->
  <xsl:template name="hook-line-description">
    <!-- Example: country of origin -->
    <xsl:if test="normalize-space(ram:SpecifiedTradeProduct/ram:OriginTradeCountry/ram:ID) != ''">
      <small>[[origin-country]][[:]]<xsl:value-of select="ram:SpecifiedTradeProduct/ram:OriginTradeCountry/ram:ID"/></small>
    </xsl:if>
    
  </xsl:template>

  <!-- After the invoice line table, before the footer. -->
  <xsl:template name="hook-after-lines">
    <xsl:param name="doc"/><xsl:param name="agr"/><xsl:param name="dlv"/><xsl:param name="stl"/><xsl:param name="sum"/><xsl:param name="cur"/>
    <!-- Example: number of invoice lines with an allowance
    <div class="box"><p><small>[[lines-with-allowance]][[:]]</small><xsl:value-of select="count(/rsm:CrossIndustryInvoice/rsm:SupplyChainTradeTransaction/ram:IncludedSupplyChainTradeLineItem[ram:SpecifiedLineTradeSettlement/ram:SpecifiedTradeAllowanceCharge])"/></p></div>
    -->
  </xsl:template>

</xsl:stylesheet>
