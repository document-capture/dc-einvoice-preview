<?xml version="1.0" encoding="UTF-8"?>
<!--
  Document Capture preview - UBL core (XRechnung UBL, Peppol BIS Billing 3).
  XSLT 1.0. Input: ubl:Invoice or ubl:CreditNote (also inside a Peppol SBDH envelope).
  Every section calls a hook template of src/hooks/ubl-hooks.xsl.
  Do not edit for customer changes - use the hooks file.
-->
<xsl:stylesheet version="1.0"
  xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
  xmlns:inv="urn:oasis:names:specification:ubl:schema:xsd:Invoice-2"
  xmlns:cn="urn:oasis:names:specification:ubl:schema:xsd:CreditNote-2"
  xmlns:cac="urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2"
  xmlns:cbc="urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2"
  exclude-result-prefixes="inv cn cac cbc">

  <!-- ============================================================ ROOT -->
  <xsl:template match="/">
    <xsl:choose>
      <xsl:when test="inv:Invoice | cn:CreditNote">
        <xsl:apply-templates select="inv:Invoice | cn:CreditNote"/>
      </xsl:when>
      <!-- Peppol SBDH envelope: StandardBusinessDocument / Invoice -->
      <xsl:when test="*/inv:Invoice | */cn:CreditNote">
        <xsl:apply-templates select="(*/inv:Invoice | */cn:CreditNote)[1]"/>
      </xsl:when>
      <xsl:when test="*[local-name() = 'html']">
        <xsl:call-template name="passthrough"/>
      </xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="not-supported"><xsl:with-param name="expected" select="'Invoice / CreditNote (UBL)'"/></xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="inv:Invoice | cn:CreditNote">
    <xsl:variable name="doc" select="."/>
    <xsl:variable name="sum" select="cac:LegalMonetaryTotal"/>
    <xsl:variable name="cur" select="string(cbc:DocumentCurrencyCode)"/>
    <xsl:variable name="lines" select="cac:InvoiceLine | cac:CreditNoteLine"/>
    <xsl:variable name="title">
      <xsl:call-template name="doc-title"><xsl:with-param name="code" select="string(cbc:InvoiceTypeCode | cbc:CreditNoteTypeCode)"/></xsl:call-template>
    </xsl:variable>
    <!-- VAT total in document currency (a second TaxTotal may carry the tax currency) -->
    <xsl:variable name="tt" select="(cac:TaxTotal[cbc:TaxAmount/@currencyID = $cur] | cac:TaxTotal[not(cbc:TaxAmount/@currencyID)])[1]"/>
    <xsl:variable name="vat">
      <xsl:choose>
        <xsl:when test="$tt"><xsl:value-of select="$tt/cbc:TaxAmount"/></xsl:when>
        <xsl:otherwise><xsl:value-of select="cac:TaxTotal[1]/cbc:TaxAmount"/></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="subs" select="($tt | cac:TaxTotal[not($tt)][1])/cac:TaxSubtotal"/>

    <html lang="[[lang]]">
      <head>
        <meta charset="UTF-8"/>
        <meta name="viewport" content="width=device-width,initial-scale=1"/>
        <title><xsl:value-of select="concat($title, ' ', cbc:ID)"/></title>
        <xsl:call-template name="css"/>
      </head>
      <body>
        <main>
          <xsl:call-template name="ubl-body">
            <xsl:with-param name="doc" select="$doc"/><xsl:with-param name="sum" select="$sum"/><xsl:with-param name="cur" select="$cur"/>
            <xsl:with-param name="lines" select="$lines"/><xsl:with-param name="title" select="$title"/><xsl:with-param name="vat" select="$vat"/>
            <xsl:with-param name="subs" select="$subs"/>
          </xsl:call-template>
          <xsl:call-template name="footer"/>
        </main>
      </body>
    </html>
  </xsl:template>

  <!-- ============================================================ UBL BODY -->
  <xsl:template name="ubl-body">
    <xsl:param name="doc"/><xsl:param name="sum"/><xsl:param name="cur"/><xsl:param name="lines"/>
    <xsl:param name="title"/><xsl:param name="vat"/><xsl:param name="subs"/>
    <xsl:variable name="dlv" select="$doc/cac:Delivery[1]"/>
          <!-- Header -->
          <header>
            <div>
              <small><xsl:variable name="gid" select="translate(string($doc/cbc:CustomizationID), 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyz')"/><xsl:choose><xsl:when test="contains($gid, 'xrechnung')">XRechnung</xsl:when><xsl:when test="contains($gid, 'peppol')">Peppol BIS 3</xsl:when><xsl:when test="contains($gid, 'difi.no') or contains($gid, 'ehf')">EHF</xsl:when><xsl:otherwise>[[e-invoice]]</xsl:otherwise></xsl:choose> (UBL)</small>
              <h1><xsl:value-of select="concat($title, ' ', $doc/cbc:ID)"/></h1><xsl:call-template name="hint"/>
            </div>
            <dl class="meta">
              <xsl:call-template name="meta"><xsl:with-param name="label">[[invoice-date]]</xsl:with-param>
                <xsl:with-param name="value"><xsl:call-template name="date"><xsl:with-param name="d" select="$doc/cbc:IssueDate"/></xsl:call-template></xsl:with-param></xsl:call-template>
              <xsl:if test="normalize-space($dlv/cbc:ActualDeliveryDate) != ''">
                <xsl:call-template name="meta"><xsl:with-param name="label">[[delivery-date]]</xsl:with-param>
                  <xsl:with-param name="value"><xsl:call-template name="date"><xsl:with-param name="d" select="$dlv/cbc:ActualDeliveryDate"/></xsl:call-template></xsl:with-param></xsl:call-template>
              </xsl:if>
              <xsl:if test="$doc/cac:InvoicePeriod">
                <xsl:call-template name="meta"><xsl:with-param name="label">[[service-period]]</xsl:with-param>
                  <xsl:with-param name="value">
                    <xsl:call-template name="date"><xsl:with-param name="d" select="$doc/cac:InvoicePeriod/cbc:StartDate"/></xsl:call-template>
                    <xsl:text> – </xsl:text>
                    <xsl:call-template name="date"><xsl:with-param name="d" select="$doc/cac:InvoicePeriod/cbc:EndDate"/></xsl:call-template>
                  </xsl:with-param></xsl:call-template>
              </xsl:if>
              <xsl:call-template name="meta"><xsl:with-param name="label">[[doc-type]]</xsl:with-param>
                <xsl:with-param name="value" select="string($doc/cbc:InvoiceTypeCode | $doc/cbc:CreditNoteTypeCode)"/></xsl:call-template>
              <xsl:call-template name="meta"><xsl:with-param name="label">[[currency]]</xsl:with-param>
                <xsl:with-param name="value" select="$cur"/></xsl:call-template>
              <xsl:if test="normalize-space($doc/cbc:BuyerReference) != ''">
                <xsl:call-template name="meta"><xsl:with-param name="label">[[buyer-reference]]</xsl:with-param>
                  <xsl:with-param name="value" select="string($doc/cbc:BuyerReference)"/></xsl:call-template>
              </xsl:if>
              <xsl:call-template name="hook-header-meta"><xsl:with-param name="doc" select="$doc"/><xsl:with-param name="sum" select="$sum"/><xsl:with-param name="cur" select="$cur"/></xsl:call-template>
            </dl>
          </header>

          <!-- Parties -->
          <div class="grid">
            <xsl:apply-templates select="$doc/cac:AccountingSupplierParty/cac:Party" mode="party"><xsl:with-param name="h">[[seller]]</xsl:with-param><xsl:with-param name="role">AccountingSupplierParty</xsl:with-param></xsl:apply-templates>
            <xsl:apply-templates select="$doc/cac:AccountingCustomerParty/cac:Party" mode="party"><xsl:with-param name="h">[[buyer]]</xsl:with-param><xsl:with-param name="role">AccountingCustomerParty</xsl:with-param></xsl:apply-templates>
          </div>
          <xsl:if test="$doc/cac:PayeeParty | $doc/cac:TaxRepresentativeParty | $dlv/cac:DeliveryParty | $dlv/cac:DeliveryLocation">
            <div class="grid">
              <xsl:apply-templates select="$doc/cac:PayeeParty" mode="party"><xsl:with-param name="h">[[payee]]</xsl:with-param><xsl:with-param name="role">PayeeParty</xsl:with-param></xsl:apply-templates>
              <xsl:apply-templates select="$doc/cac:TaxRepresentativeParty" mode="party"><xsl:with-param name="h">[[tax-rep]]</xsl:with-param><xsl:with-param name="role">TaxRepresentativeParty</xsl:with-param></xsl:apply-templates>
              <xsl:if test="$dlv/cac:DeliveryParty | $dlv/cac:DeliveryLocation">
                <xsl:variable name="ad" select="$dlv/cac:DeliveryLocation/cac:Address"/>
                <section>
                  <h2>[[ship-to]]</h2>
                  <xsl:if test="normalize-space($dlv/cac:DeliveryParty/cac:PartyName/cbc:Name) != ''"><b><xsl:value-of select="$dlv/cac:DeliveryParty/cac:PartyName/cbc:Name"/></b></xsl:if>
                  <xsl:call-template name="address"><xsl:with-param name="ad" select="$ad"/></xsl:call-template>
                  <xsl:for-each select="$dlv/cac:DeliveryLocation/cbc:ID[normalize-space(.) != '']">
                    <p><small>[[identifier]]<xsl:if test="@schemeID"> (<xsl:value-of select="@schemeID"/>)</xsl:if>[[:]]</small><xsl:value-of select="."/></p>
                  </xsl:for-each>
                  <xsl:for-each select="$dlv/cac:DeliveryParty"><xsl:call-template name="hook-party"><xsl:with-param name="role" select="'Delivery'"/></xsl:call-template></xsl:for-each>
                </section>
              </xsl:if>
            </div>
          </xsl:if>

          <xsl:call-template name="hook-after-parties"><xsl:with-param name="doc" select="$doc"/><xsl:with-param name="sum" select="$sum"/><xsl:with-param name="cur" select="$cur"/></xsl:call-template>

          <!-- Totals -->
          <div class="totals">
            <div><small>[[net-amount]]</small><strong><xsl:call-template name="amt"><xsl:with-param name="v" select="$sum/cbc:TaxExclusiveAmount"/></xsl:call-template><xsl:value-of select="concat(' ', $cur)"/></strong></div>
            <div><small>[[vat]]</small><strong><xsl:call-template name="amt"><xsl:with-param name="v" select="$vat"/></xsl:call-template><xsl:value-of select="concat(' ', $cur)"/></strong></div>
            <div><small>[[gross-amount]]</small><strong><xsl:call-template name="amt"><xsl:with-param name="v" select="$sum/cbc:TaxInclusiveAmount"/></xsl:call-template><xsl:value-of select="concat(' ', $cur)"/></strong></div>
            <div><small>[[amount-due]]</small><strong><xsl:call-template name="amt"><xsl:with-param name="v" select="$sum/cbc:PayableAmount"/></xsl:call-template><xsl:value-of select="concat(' ', $cur)"/></strong></div>
            <xsl:call-template name="hook-totals"><xsl:with-param name="doc" select="$doc"/><xsl:with-param name="sum" select="$sum"/><xsl:with-param name="cur" select="$cur"/></xsl:call-template>
          </div>

          <!-- Payment / amounts -->
          <div class="grid">
            <section>
              <h2>[[payment-terms]]</h2>
              <xsl:for-each select="$doc/cac:PaymentTerms/cbc:Note">
                <xsl:call-template name="terms"><xsl:with-param name="s" select="string(.)"/></xsl:call-template>
              </xsl:for-each>
              <xsl:if test="normalize-space($doc/cbc:DueDate) != ''"><p><small>[[due-date]][[:]]</small><xsl:call-template name="date"><xsl:with-param name="d" select="$doc/cbc:DueDate"/></xsl:call-template></p></xsl:if>
              <xsl:for-each select="$doc/cac:PaymentMeans">
                <h2 style="margin-top:10px">[[payment-means]] <xsl:call-template name="means"><xsl:with-param name="c" select="normalize-space(cbc:PaymentMeansCode)"/></xsl:call-template></h2>
                <xsl:if test="normalize-space(cbc:PaymentMeansCode/@name) != ''"><p><xsl:value-of select="cbc:PaymentMeansCode/@name"/></p></xsl:if>
                <xsl:if test="normalize-space(cbc:PaymentDueDate) != ''"><p><small>[[due-date]][[:]]</small><xsl:call-template name="date"><xsl:with-param name="d" select="cbc:PaymentDueDate"/></xsl:call-template></p></xsl:if>
                <xsl:if test="normalize-space(cbc:PaymentID) != ''"><p><small>[[payment-reference]][[:]]</small><xsl:value-of select="cbc:PaymentID"/></p></xsl:if>
                <xsl:for-each select="cac:PayeeFinancialAccount">
                  <xsl:if test="normalize-space(cbc:Name) != ''"><p><small>[[account-holder]][[:]]</small><xsl:value-of select="cbc:Name"/></p></xsl:if>
                  <xsl:if test="normalize-space(cbc:ID) != ''"><xsl:variable name="acc" select="translate(normalize-space(cbc:ID), ' ', '')"/><p><small><xsl:choose><xsl:when test="string-length($acc) &gt;= 15 and translate(substring($acc, 1, 2), 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', '') = '' and string(number(substring($acc, 3, 2))) != 'NaN'">IBAN[[:]]</xsl:when><xsl:otherwise>[[account]][[:]]</xsl:otherwise></xsl:choose></small><xsl:value-of select="cbc:ID"/></p></xsl:if>
                  <xsl:if test="normalize-space(cac:FinancialInstitutionBranch/cbc:ID) != ''"><p><small>BIC[[:]]</small><xsl:value-of select="cac:FinancialInstitutionBranch/cbc:ID"/></p></xsl:if>
                </xsl:for-each>
                <xsl:if test="normalize-space(cac:PaymentMandate/cbc:ID) != ''"><p><small>[[mandate]][[:]]</small><xsl:value-of select="cac:PaymentMandate/cbc:ID"/></p></xsl:if>
                <xsl:if test="normalize-space(cac:PaymentMandate/cac:PayerFinancialAccount/cbc:ID) != ''"><p><small>[[debited-account]][[:]]</small><xsl:value-of select="cac:PaymentMandate/cac:PayerFinancialAccount/cbc:ID"/></p></xsl:if>
                <xsl:if test="cac:CardAccount"><p><small>[[card]][[:]]</small><xsl:value-of select="cac:CardAccount/cbc:PrimaryAccountNumberID"/><xsl:if test="normalize-space(cac:CardAccount/cbc:HolderName) != ''"> · <xsl:value-of select="cac:CardAccount/cbc:HolderName"/></xsl:if></p></xsl:if>
              </xsl:for-each>
              <xsl:for-each select="$doc/cac:AccountingSupplierParty/cac:Party/cac:PartyIdentification/cbc:ID[@schemeID = 'SEPA']">
                <p><small>[[creditor-id]][[:]]</small><xsl:value-of select="."/></p>
              </xsl:for-each>
              <xsl:call-template name="hook-payment"><xsl:with-param name="doc" select="$doc"/><xsl:with-param name="sum" select="$sum"/><xsl:with-param name="cur" select="$cur"/></xsl:call-template>
            </section>
            <section>
              <h2>[[amounts]]</h2>
              <table>
                <tbody>
                  <xsl:call-template name="sumrow"><xsl:with-param name="label">[[sum-lines]]</xsl:with-param><xsl:with-param name="v" select="$sum/cbc:LineExtensionAmount"/></xsl:call-template>
                  <xsl:call-template name="sumrow"><xsl:with-param name="label">[[sum-allowances]]</xsl:with-param><xsl:with-param name="v" select="$sum/cbc:AllowanceTotalAmount"/></xsl:call-template>
                  <xsl:call-template name="sumrow"><xsl:with-param name="label">[[sum-charges]]</xsl:with-param><xsl:with-param name="v" select="$sum/cbc:ChargeTotalAmount"/></xsl:call-template>
                  <xsl:call-template name="sumrow"><xsl:with-param name="label">[[total-net]]</xsl:with-param><xsl:with-param name="v" select="$sum/cbc:TaxExclusiveAmount"/></xsl:call-template>
                  <tr><td class="l">[[vat]]</td><td><xsl:call-template name="amt"><xsl:with-param name="v" select="$vat"/></xsl:call-template></td></tr>
                  <xsl:call-template name="sumrow"><xsl:with-param name="label">[[total-gross]]</xsl:with-param><xsl:with-param name="v" select="$sum/cbc:TaxInclusiveAmount"/></xsl:call-template>
                  <xsl:call-template name="sumrow"><xsl:with-param name="label">[[prepaid]]</xsl:with-param><xsl:with-param name="v" select="$sum/cbc:PrepaidAmount"/></xsl:call-template>
                  <xsl:call-template name="sumrow"><xsl:with-param name="label">[[rounding]]</xsl:with-param><xsl:with-param name="v" select="$sum/cbc:PayableRoundingAmount"/></xsl:call-template>
                  <tr><th class="l">[[amount-due]]</th><th><xsl:call-template name="amt"><xsl:with-param name="v" select="$sum/cbc:PayableAmount"/></xsl:call-template></th></tr>
                </tbody>
              </table>
            </section>
          </div>

          <!-- VAT breakdown -->
          <xsl:if test="$subs">
            <div class="scroll">
              <table>
                <caption>[[vat-breakdown]]</caption>
                <thead><tr><th class="l">[[category]]</th><th>[[rate]]</th><th>[[basis]] (<xsl:value-of select="$cur"/>)</th><th>[[tax]] (<xsl:value-of select="$cur"/>)</th><th class="l">[[exemption-reason]]</th></tr></thead>
                <tbody>
                  <xsl:for-each select="$subs">
                    <tr>
                      <td class="l"><xsl:call-template name="vatcat"><xsl:with-param name="c" select="normalize-space(cac:TaxCategory/cbc:ID)"/></xsl:call-template></td>
                      <td><xsl:call-template name="rate"><xsl:with-param name="v" select="cac:TaxCategory/cbc:Percent"/></xsl:call-template></td>
                      <td><xsl:call-template name="amt"><xsl:with-param name="v" select="cbc:TaxableAmount"/></xsl:call-template></td>
                      <td><xsl:call-template name="amt"><xsl:with-param name="v" select="cbc:TaxAmount"/></xsl:call-template></td>
                      <td class="l"><xsl:value-of select="cac:TaxCategory/cbc:TaxExemptionReason"/><xsl:if test="normalize-space(cac:TaxCategory/cbc:TaxExemptionReasonCode) != ''"> <small><xsl:value-of select="cac:TaxCategory/cbc:TaxExemptionReasonCode"/></small></xsl:if></td>
                    </tr>
                  </xsl:for-each>
                </tbody>
              </table>
            </div>
          </xsl:if>

          <!-- Document level allowances / charges -->
          <xsl:if test="$doc/cac:AllowanceCharge">
            <div class="scroll">
              <table>
                <caption>[[doc-allowances]]</caption>
                <thead><tr><th class="l">[[kind]]</th><th class="l">[[reason]]</th><th>[[basis]]</th><th>[[percent]]</th><th>[[vat-short]]</th><th>[[amount]] (<xsl:value-of select="$cur"/>)</th></tr></thead>
                <tbody>
                  <xsl:for-each select="$doc/cac:AllowanceCharge">
                    <tr>
                      <td class="l"><xsl:choose><xsl:when test="normalize-space(cbc:ChargeIndicator) = 'true'">[[charge]]</xsl:when><xsl:otherwise>[[allowance]]</xsl:otherwise></xsl:choose></td>
                      <td class="l"><xsl:value-of select="cbc:AllowanceChargeReason"/><xsl:if test="normalize-space(cbc:AllowanceChargeReasonCode) != ''"> <small><xsl:value-of select="cbc:AllowanceChargeReasonCode"/></small></xsl:if></td>
                      <td><xsl:call-template name="amt"><xsl:with-param name="v" select="cbc:BaseAmount"/></xsl:call-template></td>
                      <td><xsl:call-template name="rate"><xsl:with-param name="v" select="cbc:MultiplierFactorNumeric"/></xsl:call-template></td>
                      <td><xsl:call-template name="rate"><xsl:with-param name="v" select="cac:TaxCategory/cbc:Percent"/></xsl:call-template><xsl:if test="normalize-space(cac:TaxCategory/cbc:ID) != ''"> <small><xsl:value-of select="cac:TaxCategory/cbc:ID"/></small></xsl:if></td>
                      <td><xsl:call-template name="amt"><xsl:with-param name="v" select="cbc:Amount"/></xsl:call-template></td>
                    </tr>
                  </xsl:for-each>
                </tbody>
              </table>
            </div>
          </xsl:if>

          <!-- References -->
          <xsl:variable name="refs" select="$doc/cac:OrderReference/cbc:SalesOrderID | $doc/cac:OrderReference/cbc:ID | $doc/cac:ContractDocumentReference | $doc/cac:OriginatorDocumentReference | $doc/cac:AdditionalDocumentReference[normalize-space(cbc:DocumentTypeCode) = '130'] | $doc/cac:ProjectReference | $doc/cac:DespatchDocumentReference | $doc/cac:ReceiptDocumentReference | $doc/cac:BillingReference/cac:InvoiceDocumentReference | $doc/cbc:AccountingCost"/>
          <xsl:if test="$refs[normalize-space(.) != '']">
            <div class="box">
              <h2>[[references]]</h2>
              <xsl:for-each select="$refs[normalize-space(.) != '']">
                <p>
                  <small>
                    <xsl:choose>
                      <xsl:when test="self::cbc:ID">[[order-no]][[:]]</xsl:when>
                      <xsl:when test="self::cbc:SalesOrderID">[[sales-order-no]][[:]]</xsl:when>
                      <xsl:when test="self::cac:ContractDocumentReference">[[contract-no]][[:]]</xsl:when>
                      <xsl:when test="self::cac:ProjectReference">[[project]][[:]]</xsl:when>
                      <xsl:when test="self::cac:DespatchDocumentReference">[[despatch-advice]][[:]]</xsl:when>
                      <xsl:when test="self::cac:ReceiptDocumentReference">[[receiving-advice]][[:]]</xsl:when>
                      <xsl:when test="self::cac:InvoiceDocumentReference">[[preceding-invoice]][[:]]</xsl:when>
                      <xsl:when test="self::cbc:AccountingCost">[[accounting-ref]][[:]]</xsl:when>
                      <xsl:when test="self::cac:OriginatorDocumentReference">[[tender-lot]][[:]]</xsl:when>
                      <xsl:otherwise>[[object-id]][[:]]</xsl:otherwise>
                    </xsl:choose>
                  </small>
                  <xsl:choose>
                    <xsl:when test="self::cbc:*"><xsl:call-template name="commas"><xsl:with-param name="s" select="normalize-space(.)"/></xsl:call-template></xsl:when>
                    <xsl:otherwise><xsl:call-template name="commas"><xsl:with-param name="s" select="normalize-space(cbc:ID)"/></xsl:call-template></xsl:otherwise>
                  </xsl:choose>
                  <xsl:if test="normalize-space(cbc:DocumentDescription) != ''"> · <xsl:value-of select="cbc:DocumentDescription"/></xsl:if>
                  <xsl:if test="normalize-space(cbc:IssueDate) != ''"> · <xsl:call-template name="date"><xsl:with-param name="d" select="cbc:IssueDate"/></xsl:call-template></xsl:if>
                </p>
              </xsl:for-each>
            </div>
          </xsl:if>

          <!-- Notes: XRechnung writes the subject code as #CODE#text -->
          <xsl:if test="$doc/cbc:Note[normalize-space(.) != '']">
            <div class="box">
              <h2>[[notes]]</h2>
              <xsl:for-each select="$doc/cbc:Note[normalize-space(.) != '']">
                <xsl:variable name="code" select="substring-before(substring-after(., '#'), '#')"/>
                <xsl:choose>
                  <xsl:when test="starts-with(normalize-space(.), '#') and string-length($code) &gt; 0 and string-length($code) &lt;= 3">
                    <p class="note"><small><xsl:value-of select="$code"/>[[:]]</small><xsl:value-of select="substring-after(substring-after(., '#'), '#')"/></p>
                  </xsl:when>
                  <xsl:otherwise><p class="note"><xsl:value-of select="."/></p></xsl:otherwise>
                </xsl:choose>
              </xsl:for-each>
            </div>
          </xsl:if>

          <!-- Attachments: supporting documents (embedded file or external link), listed only -->
          <xsl:variable name="att" select="$doc/cac:AdditionalDocumentReference[not(normalize-space(cbc:DocumentTypeCode) = '130')]"/>
          <xsl:if test="$att">
            <div class="scroll">
              <table>
                <caption>[[attachments]] (<xsl:value-of select="count($att)"/>)</caption>
                <thead><tr><th class="l">[[identifier]]</th><th class="l">[[attachment-desc]]</th><th class="l">[[file-name]]</th><th class="l">[[file-type]]</th><th>[[file-size]]</th></tr></thead>
                <tbody>
                  <xsl:for-each select="$att">
                    <xsl:variable name="bin" select="cac:Attachment/cbc:EmbeddedDocumentBinaryObject"/>
                    <xsl:variable name="uri" select="normalize-space(cac:Attachment/cac:ExternalReference/cbc:URI)"/>
                    <tr>
                      <td class="l"><xsl:value-of select="cbc:ID"/></td>
                      <td class="l"><xsl:value-of select="cbc:DocumentDescription"/></td>
                      <td class="l">
                        <xsl:value-of select="$bin/@filename"/>
                        <xsl:if test="$uri != ''"><small>[[external-link]][[:]]<xsl:value-of select="$uri"/></small></xsl:if>
                        <xsl:if test="not($bin) and $uri = ''"><small>[[not-embedded]]</small></xsl:if>
                      </td>
                      <td class="l"><xsl:value-of select="$bin/@mimeCode"/></td>
                      <td><xsl:if test="$bin"><xsl:call-template name="filesize"><xsl:with-param name="b64" select="string-length($bin)"/></xsl:call-template></xsl:if></td>
                    </tr>
                  </xsl:for-each>
                </tbody>
              </table>
            </div>
          </xsl:if>

          <xsl:call-template name="hook-before-lines"><xsl:with-param name="doc" select="$doc"/><xsl:with-param name="sum" select="$sum"/><xsl:with-param name="cur" select="$cur"/></xsl:call-template>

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

          <xsl:call-template name="hook-after-lines"><xsl:with-param name="doc" select="$doc"/><xsl:with-param name="sum" select="$sum"/><xsl:with-param name="cur" select="$cur"/></xsl:call-template>
  </xsl:template>

  <!-- ============================================================ LINE -->
  <!-- Invoice line, credit note line and XRechnung sub-lines (extension) -->
  <xsl:template match="cac:InvoiceLine | cac:CreditNoteLine | cac:SubInvoiceLine | cac:SubCreditNoteLine">
    <xsl:param name="prefix"/>
    <xsl:variable name="it" select="cac:Item"/>
    <xsl:variable name="q" select="cbc:InvoicedQuantity | cbc:CreditedQuantity"/>
    <xsl:variable name="pr" select="cac:Price"/>
    <tr>
      <td class="l"><xsl:value-of select="concat($prefix, cbc:ID)"/></td>
      <td class="l"><xsl:value-of select="$it/cac:SellersItemIdentification/cbc:ID"/></td>
      <td class="l">
        <xsl:value-of select="$it/cbc:Name"/>
        <xsl:if test="normalize-space($it/cbc:Description) != '' and string($it/cbc:Description) != string($it/cbc:Name)"><small><xsl:value-of select="$it/cbc:Description"/></small></xsl:if>
        <xsl:for-each select="cbc:Note[normalize-space(.) != '']"><small><xsl:value-of select="."/></small></xsl:for-each>
        <xsl:for-each select="$it/cac:AdditionalItemProperty[normalize-space(cbc:Value) != '']"><small><xsl:value-of select="cbc:Name"/>[[:]]<xsl:value-of select="cbc:Value"/></small></xsl:for-each>
        <xsl:if test="normalize-space(cac:OrderLineReference/cbc:LineID) != ''"><small>[[order-line]][[:]]<xsl:value-of select="cac:OrderLineReference/cbc:LineID"/></small></xsl:if>
        <xsl:if test="cac:InvoicePeriod"><small>[[period]][[:]]<xsl:call-template name="date"><xsl:with-param name="d" select="cac:InvoicePeriod/cbc:StartDate"/></xsl:call-template> – <xsl:call-template name="date"><xsl:with-param name="d" select="cac:InvoicePeriod/cbc:EndDate"/></xsl:call-template></small></xsl:if>
        <xsl:for-each select="cac:AllowanceCharge">
          <small>
            <xsl:choose><xsl:when test="normalize-space(cbc:ChargeIndicator) = 'true'">[[charge]]</xsl:when><xsl:otherwise>[[allowance]]</xsl:otherwise></xsl:choose>
            <xsl:if test="normalize-space(cbc:AllowanceChargeReason) != ''"><xsl:value-of select="concat(' ', cbc:AllowanceChargeReason)"/></xsl:if>
            <xsl:if test="cbc:MultiplierFactorNumeric"> (<xsl:call-template name="rate"><xsl:with-param name="v" select="cbc:MultiplierFactorNumeric"/></xsl:call-template>)</xsl:if>
            <xsl:text>[[:]]</xsl:text><xsl:call-template name="amt"><xsl:with-param name="v" select="cbc:Amount"/></xsl:call-template>
          </small>
        </xsl:for-each>
        <xsl:call-template name="hook-line-description"/>
      </td>
      <td><xsl:call-template name="num"><xsl:with-param name="v" select="$q"/></xsl:call-template><xsl:if test="$q/@unitCode"><xsl:text> </xsl:text><xsl:call-template name="unit"><xsl:with-param name="c" select="string($q/@unitCode)"/></xsl:call-template></xsl:if></td>
      <td>
        <xsl:call-template name="price"><xsl:with-param name="v" select="$pr/cbc:PriceAmount"/></xsl:call-template>
        <xsl:if test="string(number($pr/cbc:BaseQuantity)) != 'NaN' and number($pr/cbc:BaseQuantity) != 1"><small>[[per]] <xsl:call-template name="num"><xsl:with-param name="v" select="$pr/cbc:BaseQuantity"/></xsl:call-template><xsl:if test="$pr/cbc:BaseQuantity/@unitCode"><xsl:text> </xsl:text><xsl:call-template name="unit"><xsl:with-param name="c" select="string($pr/cbc:BaseQuantity/@unitCode)"/></xsl:call-template></xsl:if></small></xsl:if>
      </td>
      <td><xsl:for-each select="$it/cac:ClassifiedTaxCategory"><xsl:call-template name="rate"><xsl:with-param name="v" select="cbc:Percent"/></xsl:call-template><xsl:if test="normalize-space(cbc:ID) != ''"><small><xsl:value-of select="cbc:ID"/></small></xsl:if></xsl:for-each></td>
      <td><xsl:call-template name="amt"><xsl:with-param name="v" select="cbc:LineExtensionAmount"/></xsl:call-template></td>
      <xsl:call-template name="hook-line-cells"/>
    </tr>
    <xsl:apply-templates select="cac:SubInvoiceLine | cac:SubCreditNoteLine"><xsl:with-param name="prefix" select="concat($prefix, '↳ ')"/></xsl:apply-templates>
  </xsl:template>

  <!-- ============================================================ PARTY -->
  <xsl:template match="*" mode="party">
    <xsl:param name="h"/>
    <xsl:param name="role"/>
    <!-- PayeeParty / TaxRepresentativeParty are the party itself; others wrap a cac:Party -->
    <xsl:variable name="legal" select="normalize-space(cac:PartyLegalEntity/cbc:RegistrationName)"/>
    <xsl:variable name="trade" select="normalize-space(cac:PartyName/cbc:Name)"/>
    <xsl:variable name="ct" select="cac:Contact"/>
    <section>
      <h2><xsl:value-of select="$h"/></h2>
      <xsl:choose>
        <xsl:when test="$legal != ''">
          <b><xsl:value-of select="$legal"/></b>
          <xsl:if test="$trade != '' and $trade != $legal"><p><xsl:value-of select="$trade"/></p></xsl:if>
        </xsl:when>
        <xsl:when test="$trade != ''"><b><xsl:value-of select="$trade"/></b></xsl:when>
      </xsl:choose>
      <xsl:call-template name="address"><xsl:with-param name="ad" select="cac:PostalAddress"/></xsl:call-template>
      <xsl:for-each select="cac:PartyTaxScheme[normalize-space(cbc:CompanyID) != '']">
        <p><small><xsl:choose><xsl:when test="normalize-space(cac:TaxScheme/cbc:ID) = 'VAT'">[[vat-id]][[:]]</xsl:when><xsl:otherwise>[[tax-number]][[:]]</xsl:otherwise></xsl:choose></small><xsl:value-of select="cbc:CompanyID"/></p>
      </xsl:for-each>
      <xsl:for-each select="cac:PartyIdentification/cbc:ID[normalize-space(.) != '' and not(@schemeID = 'SEPA')]">
        <p><small>[[identifier]]<xsl:if test="@schemeID"> (<xsl:value-of select="@schemeID"/>)</xsl:if>[[:]]</small><xsl:value-of select="."/></p>
      </xsl:for-each>
      <xsl:if test="normalize-space(cac:PartyLegalEntity/cbc:CompanyID) != ''"><p><small>[[register-no]][[:]]</small><xsl:value-of select="cac:PartyLegalEntity/cbc:CompanyID"/></p></xsl:if>
      <xsl:if test="normalize-space(cbc:EndpointID) != ''"><p><small>[[e-address]]<xsl:if test="cbc:EndpointID/@schemeID"> (<xsl:value-of select="cbc:EndpointID/@schemeID"/>)</xsl:if>[[:]]</small><xsl:value-of select="cbc:EndpointID"/></p></xsl:if>
      <xsl:for-each select="$ct">
        <xsl:if test="normalize-space(cbc:Name) != ''"><p><small>[[contact]][[:]]</small><xsl:value-of select="cbc:Name"/></p></xsl:if>
        <xsl:if test="normalize-space(cbc:Telephone) != ''"><p><small>[[phone]][[:]]</small><xsl:value-of select="cbc:Telephone"/></p></xsl:if>
        <xsl:if test="normalize-space(cbc:ElectronicMail) != ''"><p><small>[[email]][[:]]</small><xsl:value-of select="cbc:ElectronicMail"/></p></xsl:if>
      </xsl:for-each>
      <xsl:if test="normalize-space(cac:PartyLegalEntity/cbc:CompanyLegalForm) != ''"><p class="note"><small><xsl:value-of select="cac:PartyLegalEntity/cbc:CompanyLegalForm"/></small></p></xsl:if>
      <xsl:call-template name="hook-party"><xsl:with-param name="role" select="$role"/></xsl:call-template>
    </section>
  </xsl:template>

  <!-- Postal address (cac:PostalAddress or cac:Address) -->
  <xsl:template name="address">
    <xsl:param name="ad"/>
    <xsl:for-each select="$ad/cbc:StreetName | $ad/cbc:AdditionalStreetName | $ad/cac:AddressLine/cbc:Line"><xsl:if test="normalize-space(.) != ''"><p><xsl:value-of select="."/></p></xsl:if></xsl:for-each>
    <xsl:if test="normalize-space(concat($ad/cbc:PostalZone, $ad/cbc:CityName, $ad/cbc:CountrySubentity, $ad/cac:Country/cbc:IdentificationCode)) != ''">
      <p>
        <xsl:value-of select="normalize-space(concat($ad/cbc:PostalZone, ' ', $ad/cbc:CityName))"/>
        <xsl:if test="normalize-space($ad/cbc:CountrySubentity) != ''"><xsl:value-of select="concat(', ', $ad/cbc:CountrySubentity)"/></xsl:if>
        <xsl:if test="normalize-space($ad/cac:Country/cbc:IdentificationCode) != ''"><xsl:value-of select="concat(' · ', $ad/cac:Country/cbc:IdentificationCode)"/></xsl:if>
      </p>
    </xsl:if>
  </xsl:template>

</xsl:stylesheet>
