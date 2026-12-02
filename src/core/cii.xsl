<?xml version="1.0" encoding="UTF-8"?>
<!--
  Document Capture preview - CII core (XRechnung CII, Factur-X, ZUGFeRD).
  XSLT 1.0. Input: rsm:CrossIndustryInvoice (invoices and credit notes).
  Every section calls a hook template of src/hooks/cii-hooks.xsl.
  Do not edit for customer changes - use the hooks file.
-->
<xsl:stylesheet version="1.0"
  xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
  xmlns:rsm="urn:un:unece:uncefact:data:standard:CrossIndustryInvoice:100"
  xmlns:ram="urn:un:unece:uncefact:data:standard:ReusableAggregateBusinessInformationEntity:100"
  xmlns:udt="urn:un:unece:uncefact:data:standard:UnqualifiedDataType:100"
  xmlns:qdt="urn:un:unece:uncefact:data:standard:QualifiedDataType:100"
  exclude-result-prefixes="rsm ram udt qdt">

  <!-- ============================================================ ROOT -->
  <xsl:template match="/">
    <xsl:choose>
      <xsl:when test="rsm:CrossIndustryInvoice">
        <xsl:apply-templates select="rsm:CrossIndustryInvoice"/>
      </xsl:when>
      <xsl:when test="*[local-name() = 'html']">
        <xsl:call-template name="passthrough"/>
      </xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="not-supported"><xsl:with-param name="expected" select="'CrossIndustryInvoice (CII)'"/></xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="rsm:CrossIndustryInvoice">
    <xsl:variable name="doc" select="rsm:ExchangedDocument"/>
    <xsl:variable name="tx" select="rsm:SupplyChainTradeTransaction"/>
    <xsl:variable name="agr" select="$tx/ram:ApplicableHeaderTradeAgreement"/>
    <xsl:variable name="dlv" select="$tx/ram:ApplicableHeaderTradeDelivery"/>
    <xsl:variable name="stl" select="$tx/ram:ApplicableHeaderTradeSettlement"/>
    <xsl:variable name="sum" select="$stl/ram:SpecifiedTradeSettlementHeaderMonetarySummation"/>
    <xsl:variable name="cur" select="string($stl/ram:InvoiceCurrencyCode)"/>
    <xsl:variable name="lines" select="$tx/ram:IncludedSupplyChainTradeLineItem"/>
    <xsl:variable name="title">
      <xsl:call-template name="doc-title"><xsl:with-param name="code" select="string($doc/ram:TypeCode)"/></xsl:call-template>
    </xsl:variable>
    <xsl:variable name="vat">
      <xsl:choose>
        <xsl:when test="$sum/ram:TaxTotalAmount[@currencyID = $cur]"><xsl:value-of select="$sum/ram:TaxTotalAmount[@currencyID = $cur]"/></xsl:when>
        <xsl:when test="$sum/ram:TaxTotalAmount"><xsl:value-of select="$sum/ram:TaxTotalAmount"/></xsl:when>
        <xsl:otherwise><xsl:value-of select="sum($stl/ram:ApplicableTradeTax/ram:CalculatedAmount)"/></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>

    <html lang="[[lang]]">
      <head>
        <meta charset="UTF-8"/>
        <meta name="viewport" content="width=device-width,initial-scale=1"/>
        <title><xsl:value-of select="concat($title, ' ', $doc/ram:ID)"/></title>
        <xsl:call-template name="css"/>
      </head>
      <body>
        <main>
          <xsl:call-template name="cii-body">
            <xsl:with-param name="doc" select="$doc"/><xsl:with-param name="tx" select="$tx"/><xsl:with-param name="agr" select="$agr"/>
            <xsl:with-param name="dlv" select="$dlv"/><xsl:with-param name="stl" select="$stl"/><xsl:with-param name="sum" select="$sum"/>
            <xsl:with-param name="cur" select="$cur"/><xsl:with-param name="lines" select="$lines"/><xsl:with-param name="title" select="$title"/>
            <xsl:with-param name="vat" select="$vat"/>
          </xsl:call-template>
          <xsl:call-template name="footer"/>
        </main>
      </body>
    </html>
  </xsl:template>

  <!-- ============================================================ CII BODY -->
  <xsl:template name="cii-body">
    <xsl:param name="doc"/><xsl:param name="tx"/><xsl:param name="agr"/><xsl:param name="dlv"/><xsl:param name="stl"/>
    <xsl:param name="sum"/><xsl:param name="cur"/><xsl:param name="lines"/><xsl:param name="title"/><xsl:param name="vat"/>
          <!-- Header -->
          <header>
            <div>
              <small><xsl:variable name="gid" select="translate(string(rsm:ExchangedDocumentContext/ram:GuidelineSpecifiedDocumentContextParameter/ram:ID), 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyz')"/><xsl:choose><xsl:when test="contains($gid, 'xrechnung')">XRechnung</xsl:when><xsl:when test="contains($gid, 'factur-x')">Factur-X</xsl:when><xsl:when test="contains($gid, 'zugferd')">ZUGFeRD</xsl:when><xsl:otherwise>[[e-invoice]]</xsl:otherwise></xsl:choose> (CII)</small>
              <h1><xsl:value-of select="concat($title, ' ', $doc/ram:ID)"/></h1><xsl:call-template name="hint"/>
            </div>
            <dl class="meta">
              <xsl:call-template name="meta"><xsl:with-param name="label">[[invoice-date]]</xsl:with-param>
                <xsl:with-param name="value"><xsl:call-template name="date"><xsl:with-param name="d" select="$doc/ram:IssueDateTime/udt:DateTimeString"/></xsl:call-template></xsl:with-param></xsl:call-template>
              <xsl:if test="$dlv/ram:ActualDeliverySupplyChainEvent/ram:OccurrenceDateTime">
                <xsl:call-template name="meta"><xsl:with-param name="label">[[delivery-date]]</xsl:with-param>
                  <xsl:with-param name="value"><xsl:call-template name="date"><xsl:with-param name="d" select="$dlv/ram:ActualDeliverySupplyChainEvent/ram:OccurrenceDateTime/udt:DateTimeString"/></xsl:call-template></xsl:with-param></xsl:call-template>
              </xsl:if>
              <xsl:if test="$stl/ram:BillingSpecifiedPeriod">
                <xsl:call-template name="meta"><xsl:with-param name="label">[[service-period]]</xsl:with-param>
                  <xsl:with-param name="value">
                    <xsl:call-template name="date"><xsl:with-param name="d" select="$stl/ram:BillingSpecifiedPeriod/ram:StartDateTime/udt:DateTimeString"/></xsl:call-template>
                    <xsl:text> – </xsl:text>
                    <xsl:call-template name="date"><xsl:with-param name="d" select="$stl/ram:BillingSpecifiedPeriod/ram:EndDateTime/udt:DateTimeString"/></xsl:call-template>
                  </xsl:with-param></xsl:call-template>
              </xsl:if>
              <xsl:call-template name="meta"><xsl:with-param name="label">[[doc-type]]</xsl:with-param>
                <xsl:with-param name="value" select="string($doc/ram:TypeCode)"/></xsl:call-template>
              <xsl:call-template name="meta"><xsl:with-param name="label">[[currency]]</xsl:with-param>
                <xsl:with-param name="value" select="$cur"/></xsl:call-template>
              <xsl:if test="normalize-space($agr/ram:BuyerReference) != ''">
                <xsl:call-template name="meta"><xsl:with-param name="label">[[buyer-reference]]</xsl:with-param>
                  <xsl:with-param name="value" select="string($agr/ram:BuyerReference)"/></xsl:call-template>
              </xsl:if>
              <xsl:call-template name="hook-header-meta"><xsl:with-param name="doc" select="$doc"/><xsl:with-param name="agr" select="$agr"/><xsl:with-param name="dlv" select="$dlv"/><xsl:with-param name="stl" select="$stl"/><xsl:with-param name="sum" select="$sum"/><xsl:with-param name="cur" select="$cur"/></xsl:call-template>
            </dl>
          </header>

          <!-- Parties -->
          <div class="grid">
            <xsl:apply-templates select="$agr/ram:SellerTradeParty" mode="party"><xsl:with-param name="h">[[seller]]</xsl:with-param></xsl:apply-templates>
            <xsl:apply-templates select="$agr/ram:BuyerTradeParty" mode="party"><xsl:with-param name="h">[[buyer]]</xsl:with-param></xsl:apply-templates>
          </div>
          <xsl:if test="$stl/ram:PayeeTradeParty | $agr/ram:SellerTaxRepresentativeTradeParty | $dlv/ram:ShipToTradeParty">
            <div class="grid">
              <xsl:apply-templates select="$stl/ram:PayeeTradeParty" mode="party"><xsl:with-param name="h">[[payee]]</xsl:with-param></xsl:apply-templates>
              <xsl:apply-templates select="$agr/ram:SellerTaxRepresentativeTradeParty" mode="party"><xsl:with-param name="h">[[tax-rep]]</xsl:with-param></xsl:apply-templates>
              <xsl:apply-templates select="$dlv/ram:ShipToTradeParty" mode="party"><xsl:with-param name="h">[[ship-to]]</xsl:with-param></xsl:apply-templates>
            </div>
          </xsl:if>

          <xsl:call-template name="hook-after-parties"><xsl:with-param name="doc" select="$doc"/><xsl:with-param name="agr" select="$agr"/><xsl:with-param name="dlv" select="$dlv"/><xsl:with-param name="stl" select="$stl"/><xsl:with-param name="sum" select="$sum"/><xsl:with-param name="cur" select="$cur"/></xsl:call-template>

          <!-- Totals -->
          <div class="totals">
            <div><small>[[net-amount]]</small><strong><xsl:call-template name="amt"><xsl:with-param name="v" select="$sum/ram:TaxBasisTotalAmount"/></xsl:call-template><xsl:value-of select="concat(' ', $cur)"/></strong></div>
            <div><small>[[vat]]</small><strong><xsl:call-template name="amt"><xsl:with-param name="v" select="$vat"/></xsl:call-template><xsl:value-of select="concat(' ', $cur)"/></strong></div>
            <div><small>[[gross-amount]]</small><strong><xsl:call-template name="amt"><xsl:with-param name="v" select="$sum/ram:GrandTotalAmount"/></xsl:call-template><xsl:value-of select="concat(' ', $cur)"/></strong></div>
            <div><small>[[amount-due]]</small><strong><xsl:call-template name="amt"><xsl:with-param name="v" select="$sum/ram:DuePayableAmount"/></xsl:call-template><xsl:value-of select="concat(' ', $cur)"/></strong></div>
            <xsl:call-template name="hook-totals"><xsl:with-param name="doc" select="$doc"/><xsl:with-param name="agr" select="$agr"/><xsl:with-param name="dlv" select="$dlv"/><xsl:with-param name="stl" select="$stl"/><xsl:with-param name="sum" select="$sum"/><xsl:with-param name="cur" select="$cur"/></xsl:call-template>
          </div>

          <!-- Payment / amounts -->
          <div class="grid">
            <section>
              <h2>[[payment-terms]]</h2>
              <xsl:for-each select="$stl/ram:SpecifiedTradePaymentTerms">
                <xsl:call-template name="terms"><xsl:with-param name="s" select="string(ram:Description)"/></xsl:call-template>
                <xsl:if test="ram:DueDateDateTime"><p><small>[[due-date]][[:]]</small><xsl:call-template name="date"><xsl:with-param name="d" select="ram:DueDateDateTime/udt:DateTimeString"/></xsl:call-template></p></xsl:if>
                <xsl:if test="normalize-space(ram:DirectDebitMandateID) != ''"><p><small>[[mandate]][[:]]</small><xsl:value-of select="ram:DirectDebitMandateID"/></p></xsl:if>
              </xsl:for-each>
              <xsl:if test="normalize-space($stl/ram:PaymentReference) != ''"><p><small>[[payment-reference]][[:]]</small><xsl:value-of select="$stl/ram:PaymentReference"/></p></xsl:if>
              <xsl:if test="normalize-space($stl/ram:CreditorReferenceID) != ''"><p><small>[[creditor-id]][[:]]</small><xsl:value-of select="$stl/ram:CreditorReferenceID"/></p></xsl:if>
              <xsl:for-each select="$stl/ram:SpecifiedTradeSettlementPaymentMeans">
                <h2 style="margin-top:10px">[[payment-means]] <xsl:call-template name="means"><xsl:with-param name="c" select="string(ram:TypeCode)"/></xsl:call-template></h2>
                <xsl:if test="normalize-space(ram:Information) != ''"><p><xsl:value-of select="ram:Information"/></p></xsl:if>
                <xsl:for-each select="ram:PayeePartyCreditorFinancialAccount">
                  <xsl:if test="normalize-space(ram:AccountName) != ''"><p><small>[[account-holder]][[:]]</small><xsl:value-of select="ram:AccountName"/></p></xsl:if>
                  <xsl:if test="normalize-space(ram:IBANID) != ''"><p><small>IBAN[[:]]</small><xsl:value-of select="ram:IBANID"/></p></xsl:if>
                  <xsl:if test="normalize-space(ram:ProprietaryID) != ''"><p><small>[[account]][[:]]</small><xsl:value-of select="ram:ProprietaryID"/></p></xsl:if>
                </xsl:for-each>
                <xsl:if test="normalize-space(ram:PayeeSpecifiedCreditorFinancialInstitution/ram:BICID) != ''"><p><small>BIC[[:]]</small><xsl:value-of select="ram:PayeeSpecifiedCreditorFinancialInstitution/ram:BICID"/></p></xsl:if>
                <xsl:if test="normalize-space(ram:PayerPartyDebtorFinancialAccount/ram:IBANID) != ''"><p><small>[[debited-account]][[:]]</small><xsl:value-of select="ram:PayerPartyDebtorFinancialAccount/ram:IBANID"/></p></xsl:if>
                <xsl:if test="ram:ApplicableTradeSettlementFinancialCard"><p><small>[[card]][[:]]</small><xsl:value-of select="ram:ApplicableTradeSettlementFinancialCard/ram:ID"/><xsl:if test="ram:ApplicableTradeSettlementFinancialCard/ram:CardholderName"> · <xsl:value-of select="ram:ApplicableTradeSettlementFinancialCard/ram:CardholderName"/></xsl:if></p></xsl:if>
              </xsl:for-each>
              <xsl:call-template name="hook-payment"><xsl:with-param name="doc" select="$doc"/><xsl:with-param name="agr" select="$agr"/><xsl:with-param name="dlv" select="$dlv"/><xsl:with-param name="stl" select="$stl"/><xsl:with-param name="sum" select="$sum"/><xsl:with-param name="cur" select="$cur"/></xsl:call-template>
            </section>
            <section>
              <h2>[[amounts]]</h2>
              <table>
                <tbody>
                  <xsl:call-template name="sumrow"><xsl:with-param name="label">[[sum-lines]]</xsl:with-param><xsl:with-param name="v" select="$sum/ram:LineTotalAmount"/></xsl:call-template>
                  <xsl:call-template name="sumrow"><xsl:with-param name="label">[[sum-allowances]]</xsl:with-param><xsl:with-param name="v" select="$sum/ram:AllowanceTotalAmount"/></xsl:call-template>
                  <xsl:call-template name="sumrow"><xsl:with-param name="label">[[sum-charges]]</xsl:with-param><xsl:with-param name="v" select="$sum/ram:ChargeTotalAmount"/></xsl:call-template>
                  <xsl:call-template name="sumrow"><xsl:with-param name="label">[[total-net]]</xsl:with-param><xsl:with-param name="v" select="$sum/ram:TaxBasisTotalAmount"/></xsl:call-template>
                  <tr><td class="l">[[vat]]</td><td><xsl:call-template name="amt"><xsl:with-param name="v" select="$vat"/></xsl:call-template></td></tr>
                  <xsl:call-template name="sumrow"><xsl:with-param name="label">[[total-gross]]</xsl:with-param><xsl:with-param name="v" select="$sum/ram:GrandTotalAmount"/></xsl:call-template>
                  <xsl:call-template name="sumrow"><xsl:with-param name="label">[[prepaid]]</xsl:with-param><xsl:with-param name="v" select="$sum/ram:TotalPrepaidAmount"/></xsl:call-template>
                  <xsl:call-template name="sumrow"><xsl:with-param name="label">[[rounding]]</xsl:with-param><xsl:with-param name="v" select="$sum/ram:RoundingAmount"/></xsl:call-template>
                  <tr><th class="l">[[amount-due]]</th><th><xsl:call-template name="amt"><xsl:with-param name="v" select="$sum/ram:DuePayableAmount"/></xsl:call-template></th></tr>
                </tbody>
              </table>
            </section>
          </div>

          <!-- VAT breakdown -->
          <xsl:if test="$stl/ram:ApplicableTradeTax">
            <div class="scroll">
              <table>
                <caption>[[vat-breakdown]]</caption>
                <thead><tr><th class="l">[[category]]</th><th>[[rate]]</th><th>[[basis]] (<xsl:value-of select="$cur"/>)</th><th>[[tax]] (<xsl:value-of select="$cur"/>)</th><th class="l">[[exemption-reason]]</th></tr></thead>
                <tbody>
                  <xsl:for-each select="$stl/ram:ApplicableTradeTax">
                    <tr>
                      <td class="l"><xsl:call-template name="vatcat"><xsl:with-param name="c" select="string(ram:CategoryCode)"/></xsl:call-template></td>
                      <td><xsl:call-template name="rate"><xsl:with-param name="v" select="ram:RateApplicablePercent"/></xsl:call-template></td>
                      <td><xsl:call-template name="amt"><xsl:with-param name="v" select="ram:BasisAmount"/></xsl:call-template></td>
                      <td><xsl:call-template name="amt"><xsl:with-param name="v" select="ram:CalculatedAmount"/></xsl:call-template></td>
                      <td class="l"><xsl:value-of select="ram:ExemptionReason"/><xsl:if test="normalize-space(ram:ExemptionReasonCode) != ''"> <small><xsl:value-of select="ram:ExemptionReasonCode"/></small></xsl:if></td>
                    </tr>
                  </xsl:for-each>
                </tbody>
              </table>
            </div>
          </xsl:if>

          <!-- Document level allowances / charges -->
          <xsl:if test="$stl/ram:SpecifiedTradeAllowanceCharge">
            <div class="scroll">
              <table>
                <caption>[[doc-allowances]]</caption>
                <thead><tr><th class="l">[[kind]]</th><th class="l">[[reason]]</th><th>[[basis]]</th><th>[[percent]]</th><th>[[vat-short]]</th><th>[[amount]] (<xsl:value-of select="$cur"/>)</th></tr></thead>
                <tbody>
                  <xsl:for-each select="$stl/ram:SpecifiedTradeAllowanceCharge">
                    <tr>
                      <td class="l"><xsl:choose><xsl:when test="string(ram:ChargeIndicator/udt:Indicator) = 'true'">[[charge]]</xsl:when><xsl:otherwise>[[allowance]]</xsl:otherwise></xsl:choose></td>
                      <td class="l"><xsl:value-of select="ram:Reason"/><xsl:if test="normalize-space(ram:ReasonCode) != ''"> <small><xsl:value-of select="ram:ReasonCode"/></small></xsl:if></td>
                      <td><xsl:call-template name="amt"><xsl:with-param name="v" select="ram:BasisAmount"/></xsl:call-template></td>
                      <td><xsl:call-template name="rate"><xsl:with-param name="v" select="ram:CalculationPercent"/></xsl:call-template></td>
                      <td><xsl:call-template name="rate"><xsl:with-param name="v" select="ram:CategoryTradeTax/ram:RateApplicablePercent"/></xsl:call-template><xsl:if test="normalize-space(ram:CategoryTradeTax/ram:CategoryCode) != ''"> <small><xsl:value-of select="ram:CategoryTradeTax/ram:CategoryCode"/></small></xsl:if></td>
                      <td><xsl:call-template name="amt"><xsl:with-param name="v" select="ram:ActualAmount"/></xsl:call-template></td>
                    </tr>
                  </xsl:for-each>
                </tbody>
              </table>
            </div>
          </xsl:if>

          <!-- References -->
          <xsl:variable name="refs" select="$agr/ram:SellerOrderReferencedDocument | $agr/ram:BuyerOrderReferencedDocument | $agr/ram:ContractReferencedDocument | $agr/ram:SpecifiedProcuringProject | $agr/ram:AdditionalReferencedDocument[ram:TypeCode = '130' or ram:TypeCode = '50'] | $dlv/ram:DespatchAdviceReferencedDocument | $dlv/ram:ReceivingAdviceReferencedDocument | $stl/ram:InvoiceReferencedDocument | $stl/ram:ReceivableSpecifiedTradeAccountingAccount"/>
          <xsl:if test="$refs">
            <div class="box">
              <h2>[[references]]</h2>
              <xsl:for-each select="$refs">
                <p>
                  <small>
                    <xsl:choose>
                      <xsl:when test="self::ram:BuyerOrderReferencedDocument">[[order-no]][[:]]</xsl:when>
                      <xsl:when test="self::ram:SellerOrderReferencedDocument">[[sales-order-no]][[:]]</xsl:when>
                      <xsl:when test="self::ram:ContractReferencedDocument">[[contract-no]][[:]]</xsl:when>
                      <xsl:when test="self::ram:SpecifiedProcuringProject">[[project]][[:]]</xsl:when>
                      <xsl:when test="self::ram:DespatchAdviceReferencedDocument">[[despatch-advice]][[:]]</xsl:when>
                      <xsl:when test="self::ram:ReceivingAdviceReferencedDocument">[[receiving-advice]][[:]]</xsl:when>
                      <xsl:when test="self::ram:InvoiceReferencedDocument">[[preceding-invoice]][[:]]</xsl:when>
                      <xsl:when test="self::ram:ReceivableSpecifiedTradeAccountingAccount">[[accounting-ref]][[:]]</xsl:when>
                      <xsl:when test="ram:TypeCode = '50'">[[tender-lot]][[:]]</xsl:when>
                      <xsl:otherwise>[[object-id]][[:]]</xsl:otherwise>
                    </xsl:choose>
                  </small>
                  <xsl:call-template name="commas"><xsl:with-param name="s" select="normalize-space((ram:IssuerAssignedID | ram:ID)[1])"/></xsl:call-template>
                  <xsl:if test="normalize-space(ram:Name) != ''"> · <xsl:value-of select="ram:Name"/></xsl:if>
                  <xsl:if test="ram:FormattedIssueDateTime"> · <xsl:call-template name="date"><xsl:with-param name="d" select="ram:FormattedIssueDateTime/qdt:DateTimeString"/></xsl:call-template></xsl:if>
                </p>
              </xsl:for-each>
            </div>
          </xsl:if>

          <!-- Notes -->
          <xsl:if test="$doc/ram:IncludedNote">
            <div class="box">
              <h2>[[notes]]</h2>
              <xsl:for-each select="$doc/ram:IncludedNote">
                <p class="note"><xsl:if test="normalize-space(ram:SubjectCode) != ''"><small><xsl:value-of select="ram:SubjectCode"/>[[:]]</small></xsl:if><xsl:value-of select="ram:Content"/></p>
              </xsl:for-each>
            </div>
          </xsl:if>

          <!-- Attachments: supporting documents (embedded file or external link), listed only -->
          <xsl:variable name="att" select="$agr/ram:AdditionalReferencedDocument[not(ram:TypeCode = '130' or ram:TypeCode = '50')]"/>
          <xsl:if test="$att">
            <div class="scroll">
              <table>
                <caption>[[attachments]] (<xsl:value-of select="count($att)"/>)</caption>
                <thead><tr><th class="l">[[identifier]]</th><th class="l">[[attachment-desc]]</th><th class="l">[[file-name]]</th><th class="l">[[file-type]]</th><th>[[file-size]]</th></tr></thead>
                <tbody>
                  <xsl:for-each select="$att">
                    <xsl:variable name="bin" select="ram:AttachmentBinaryObject"/>
                    <tr>
                      <td class="l"><xsl:value-of select="ram:IssuerAssignedID"/></td>
                      <td class="l"><xsl:value-of select="ram:Name"/></td>
                      <td class="l">
                        <xsl:value-of select="$bin/@filename"/>
                        <xsl:if test="normalize-space(ram:URIID) != ''"><small>[[external-link]][[:]]<xsl:value-of select="ram:URIID"/></small></xsl:if>
                        <xsl:if test="not($bin) and normalize-space(ram:URIID) = ''"><small>[[not-embedded]]</small></xsl:if>
                      </td>
                      <td class="l"><xsl:value-of select="$bin/@mimeCode"/></td>
                      <td><xsl:if test="$bin"><xsl:call-template name="filesize"><xsl:with-param name="b64" select="string-length($bin)"/></xsl:call-template></xsl:if></td>
                    </tr>
                  </xsl:for-each>
                </tbody>
              </table>
            </div>
          </xsl:if>

          <xsl:call-template name="hook-before-lines"><xsl:with-param name="doc" select="$doc"/><xsl:with-param name="agr" select="$agr"/><xsl:with-param name="dlv" select="$dlv"/><xsl:with-param name="stl" select="$stl"/><xsl:with-param name="sum" select="$sum"/><xsl:with-param name="cur" select="$cur"/></xsl:call-template>

          <!-- Invoice lines -->
          <div class="scroll">
            <table>
              <caption>[[invoice-lines]] (<xsl:value-of select="format-number(count($lines), '#[[grp]]##0', 'loc')"/>)</caption>
              <thead><tr><th class="l">[[pos]]</th><th class="l">[[item-no]]</th><th class="l">[[description]]</th><th>[[quantity]]</th><th>[[unit-price-net]] (<xsl:value-of select="$cur"/>)</th><th>[[vat-short]]</th><th>[[line-amount-net]] (<xsl:value-of select="$cur"/>)</th><xsl:call-template name="hook-line-head"/></tr></thead>
              <tbody>
                <xsl:apply-templates select="$lines"/>
              </tbody>
            </table>
          </div>

          <xsl:call-template name="hook-after-lines"><xsl:with-param name="doc" select="$doc"/><xsl:with-param name="agr" select="$agr"/><xsl:with-param name="dlv" select="$dlv"/><xsl:with-param name="stl" select="$stl"/><xsl:with-param name="sum" select="$sum"/><xsl:with-param name="cur" select="$cur"/></xsl:call-template>
  </xsl:template>

  <!-- ============================================================ LINE -->
  <xsl:template match="ram:IncludedSupplyChainTradeLineItem">
    <xsl:variable name="p" select="ram:SpecifiedTradeProduct"/>
    <xsl:variable name="a" select="ram:SpecifiedLineTradeAgreement"/>
    <xsl:variable name="s" select="ram:SpecifiedLineTradeSettlement"/>
    <xsl:variable name="q" select="ram:SpecifiedLineTradeDelivery/ram:BilledQuantity"/>
    <xsl:variable name="np" select="$a/ram:NetPriceProductTradePrice"/>
    <tr>
      <td class="l"><xsl:value-of select="ram:AssociatedDocumentLineDocument/ram:LineID"/></td>
      <td class="l"><xsl:value-of select="$p/ram:SellerAssignedID"/></td>
      <td class="l">
        <xsl:value-of select="$p/ram:Name"/>
        <xsl:if test="normalize-space($p/ram:Description) != '' and string($p/ram:Description) != string($p/ram:Name)"><small><xsl:value-of select="$p/ram:Description"/></small></xsl:if>
        <xsl:for-each select="ram:AssociatedDocumentLineDocument/ram:IncludedNote/ram:Content[normalize-space(.) != '']"><small><xsl:value-of select="."/></small></xsl:for-each>
        <xsl:for-each select="$p/ram:ApplicableProductCharacteristic[normalize-space(ram:Value) != '']"><small><xsl:value-of select="ram:Description"/>[[:]]<xsl:value-of select="ram:Value"/></small></xsl:for-each>
        <xsl:if test="$a/ram:BuyerOrderReferencedDocument/ram:LineID"><small>[[order-line]][[:]]<xsl:value-of select="$a/ram:BuyerOrderReferencedDocument/ram:LineID"/></small></xsl:if>
        <xsl:if test="$s/ram:BillingSpecifiedPeriod"><small>[[period]][[:]]<xsl:call-template name="date"><xsl:with-param name="d" select="$s/ram:BillingSpecifiedPeriod/ram:StartDateTime/udt:DateTimeString"/></xsl:call-template> – <xsl:call-template name="date"><xsl:with-param name="d" select="$s/ram:BillingSpecifiedPeriod/ram:EndDateTime/udt:DateTimeString"/></xsl:call-template></small></xsl:if>
        <xsl:for-each select="$s/ram:SpecifiedTradeAllowanceCharge">
          <small>
            <xsl:choose><xsl:when test="string(ram:ChargeIndicator/udt:Indicator) = 'true'">[[charge]]</xsl:when><xsl:otherwise>[[allowance]]</xsl:otherwise></xsl:choose>
            <xsl:if test="normalize-space(ram:Reason) != ''"><xsl:value-of select="concat(' ', ram:Reason)"/></xsl:if>
            <xsl:if test="ram:CalculationPercent"> (<xsl:call-template name="rate"><xsl:with-param name="v" select="ram:CalculationPercent"/></xsl:call-template>)</xsl:if>
            <xsl:text>[[:]]</xsl:text><xsl:call-template name="amt"><xsl:with-param name="v" select="ram:ActualAmount"/></xsl:call-template>
          </small>
        </xsl:for-each>
        <xsl:call-template name="hook-line-description"/>
      </td>
      <td><xsl:call-template name="num"><xsl:with-param name="v" select="$q"/></xsl:call-template><xsl:if test="$q/@unitCode"><xsl:text> </xsl:text><xsl:call-template name="unit"><xsl:with-param name="c" select="string($q/@unitCode)"/></xsl:call-template></xsl:if></td>
      <td>
        <xsl:call-template name="price"><xsl:with-param name="v" select="$np/ram:ChargeAmount"/></xsl:call-template>
        <xsl:if test="string(number($np/ram:BasisQuantity[1])) != 'NaN' and number($np/ram:BasisQuantity[1]) != 1"><small>[[per]] <xsl:call-template name="num"><xsl:with-param name="v" select="$np/ram:BasisQuantity"/></xsl:call-template><xsl:if test="$np/ram:BasisQuantity/@unitCode"><xsl:text> </xsl:text><xsl:call-template name="unit"><xsl:with-param name="c" select="string($np/ram:BasisQuantity/@unitCode)"/></xsl:call-template></xsl:if></small></xsl:if>
      </td>
      <td><xsl:for-each select="$s/ram:ApplicableTradeTax"><xsl:call-template name="rate"><xsl:with-param name="v" select="ram:RateApplicablePercent"/></xsl:call-template><xsl:if test="normalize-space(ram:CategoryCode) != ''"><small><xsl:value-of select="ram:CategoryCode"/></small></xsl:if></xsl:for-each></td>
      <td><xsl:call-template name="amt"><xsl:with-param name="v" select="$s/ram:SpecifiedTradeSettlementLineMonetarySummation/ram:LineTotalAmount"/></xsl:call-template></td>
      <xsl:call-template name="hook-line-cells"/>
    </tr>
  </xsl:template>

  <!-- ============================================================ PARTY -->
  <xsl:template match="*" mode="party">
    <xsl:param name="h"/>
    <xsl:variable name="ad" select="ram:PostalTradeAddress"/>
    <xsl:variable name="ct" select="ram:DefinedTradeContact"/>
    <section>
      <h2><xsl:value-of select="$h"/></h2>
      <xsl:if test="normalize-space(ram:Name) != ''"><b><xsl:value-of select="ram:Name"/></b></xsl:if>
      <xsl:if test="normalize-space(ram:SpecifiedLegalOrganization/ram:TradingBusinessName) != '' and normalize-space(ram:SpecifiedLegalOrganization/ram:TradingBusinessName) != normalize-space(ram:Name)"><p><xsl:value-of select="ram:SpecifiedLegalOrganization/ram:TradingBusinessName"/></p></xsl:if>
      <xsl:for-each select="$ad/ram:LineOne | $ad/ram:LineTwo | $ad/ram:LineThree"><xsl:if test="normalize-space(.) != ''"><p><xsl:value-of select="."/></p></xsl:if></xsl:for-each>
      <xsl:if test="normalize-space(concat($ad/ram:PostcodeCode, $ad/ram:CityName, $ad/ram:CountrySubDivisionName, $ad/ram:CountryID)) != ''">
        <p>
          <xsl:value-of select="normalize-space(concat($ad/ram:PostcodeCode, ' ', $ad/ram:CityName))"/>
          <xsl:if test="normalize-space($ad/ram:CountrySubDivisionName) != ''"><xsl:value-of select="concat(', ', $ad/ram:CountrySubDivisionName)"/></xsl:if>
          <xsl:if test="normalize-space($ad/ram:CountryID) != ''"><xsl:value-of select="concat(' · ', $ad/ram:CountryID)"/></xsl:if>
        </p>
      </xsl:if>
      <xsl:for-each select="ram:SpecifiedTaxRegistration/ram:ID">
        <p><small><xsl:choose><xsl:when test="@schemeID = 'FC'">[[tax-number]][[:]]</xsl:when><xsl:otherwise>[[vat-id]][[:]]</xsl:otherwise></xsl:choose></small><xsl:value-of select="."/></p>
      </xsl:for-each>
      <xsl:for-each select="ram:ID | ram:GlobalID">
        <p><small>[[identifier]]<xsl:if test="@schemeID"> (<xsl:value-of select="@schemeID"/>)</xsl:if>[[:]]</small><xsl:value-of select="."/></p>
      </xsl:for-each>
      <xsl:if test="normalize-space(ram:SpecifiedLegalOrganization/ram:ID) != ''"><p><small>[[register-no]][[:]]</small><xsl:value-of select="ram:SpecifiedLegalOrganization/ram:ID"/></p></xsl:if>
      <xsl:for-each select="ram:URIUniversalCommunication/ram:URIID">
        <p><small>[[e-address]]<xsl:if test="@schemeID"> (<xsl:value-of select="@schemeID"/>)</xsl:if>[[:]]</small><xsl:value-of select="."/></p>
      </xsl:for-each>
      <xsl:for-each select="$ct">
        <xsl:if test="normalize-space(concat(ram:PersonName, ram:DepartmentName)) != ''"><p><small>[[contact]][[:]]</small><xsl:value-of select="normalize-space(concat(ram:PersonName, ' ', ram:DepartmentName))"/></p></xsl:if>
        <xsl:if test="normalize-space(ram:TelephoneUniversalCommunication/ram:CompleteNumber) != ''"><p><small>[[phone]][[:]]</small><xsl:value-of select="ram:TelephoneUniversalCommunication/ram:CompleteNumber"/></p></xsl:if>
        <xsl:if test="normalize-space(ram:EmailURIUniversalCommunication/ram:URIID) != ''"><p><small>[[email]][[:]]</small><xsl:value-of select="ram:EmailURIUniversalCommunication/ram:URIID"/></p></xsl:if>
      </xsl:for-each>
      <xsl:if test="normalize-space(ram:Description) != ''"><p class="note"><small><xsl:value-of select="ram:Description"/></small></p></xsl:if>
      <xsl:call-template name="hook-party"><xsl:with-param name="role" select="local-name()"/></xsl:call-template>
    </section>
  </xsl:template>

</xsl:stylesheet>
