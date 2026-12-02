<?xml version="1.0" encoding="UTF-8"?>
<!--
  Document Capture preview - shared library (all formats).
  XSLT 1.0 only: runs on Saxon HE 9.9 (DC conversion service, Continia Online) and .NET XslCompiledTransform (BC).
  Contains: output settings, CSS (Continia colours), number/date helpers, code lists.
  Do not edit for customer changes - use the hooks file of the format.
-->
<xsl:stylesheet version="1.0"
  xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
  xmlns:rsm="urn:un:unece:uncefact:data:standard:CrossIndustryInvoice:100"
  xmlns:ram="urn:un:unece:uncefact:data:standard:ReusableAggregateBusinessInformationEntity:100"
  xmlns:udt="urn:un:unece:uncefact:data:standard:UnqualifiedDataType:100"
  xmlns:qdt="urn:un:unece:uncefact:data:standard:QualifiedDataType:100"
  exclude-result-prefixes="rsm ram udt qdt">

  <!-- Well-formed XML output without DOCTYPE: usable as final preview and as
       input of a following step (templates with a secondary stylesheet). -->
  <xsl:output method="xml" encoding="UTF-8" indent="no" omit-xml-declaration="yes"/>
  <xsl:strip-space elements="*"/>
  <!-- Number format of the language (set by build.py from src/i18n/texts.tsv) -->
  <xsl:decimal-format name="loc" decimal-separator="[[dec]]" grouping-separator="[[grp]]" NaN="" infinity=""/>

  <!-- Result of a previous preview step (already HTML): pass through unchanged -->
  <xsl:template name="passthrough">
    <xsl:copy-of select="/node()"/>
  </xsl:template>

  <xsl:template name="not-supported">
    <xsl:param name="expected"/>
    <html lang="[[lang]]"><head><meta charset="UTF-8"/><title>[[preview]]</title></head>
    <body><p>[[no-preview]] ([[expected]][[:]]<xsl:value-of select="$expected"/>, [[found]][[:]]<xsl:value-of select="name(/*)"/>).</p></body></html>
  </xsl:template>

  <xsl:template name="hint">
    <p class="hint">[[hint]]</p>
  </xsl:template>

  <xsl:template name="footer">
    <footer class="hint">[[footer]]<small class="ver">[[preview-version]] @@FOOTER_VERSION@@</small></footer>
  </xsl:template>

  <xsl:template name="css">
        <style>
:root{--a:#052975;--i:#0a1838;--m:#6b7894;--g:#3a4a6b;--l:#dde3ee;--t:#def5ff;--s:#f6f8fb}
*{box-sizing:border-box}
body{margin:0;background:var(--s);color:var(--i);font:14px/1.5 Segoe UI,Arial,sans-serif}
main{max-width:1160px;margin:24px auto;padding:24px 32px;background:#fff;border-top:6px solid var(--a)}
h1{font-size:30px;margin:0;letter-spacing:-.02em;color:var(--a)}
.hint{color:var(--g);font-size:13px}
footer{padding:16px 0 0}
.ver{display:block;margin-top:6px;font-size:11px;color:var(--m)}
h2{font-size:15px;margin:0 0 6px;color:var(--a)}
p{margin:2px 0;overflow-wrap:anywhere}
small,dt{color:var(--m)}
header,.grid,.totals{display:flex;flex-wrap:wrap;gap:12px 32px;padding:16px 0;border-bottom:1px solid var(--l)}
header{justify-content:space-between;align-items:flex-end}
section{flex:1;min-width:230px}
.meta{display:flex;flex-wrap:wrap;gap:4px 28px;margin:0}
.meta div{min-width:110px}dt{font-size:12px}dd{margin:0;font-weight:600;overflow-wrap:anywhere}
.totals div{display:grid}.totals strong{font-size:22px;color:var(--a)}
table{width:100%;border-collapse:collapse;font-variant-numeric:tabular-nums}
th,td{padding:5px 8px;border-bottom:1px solid var(--l);text-align:right;vertical-align:top}
th{background:var(--t);color:var(--a);font-weight:600}
.l{text-align:left}
td small{display:block}
tbody tr:nth-child(even){background:var(--s)}
caption{text-align:left;font-size:17px;font-weight:bold;color:var(--a);padding:20px 0 8px}
.box{padding:16px 0;border-bottom:1px solid var(--l)}
.note{white-space:pre-wrap}
.scroll{overflow-x:auto}
@media print{body{background:#fff;font-size:9pt}main{margin:0;padding:0;max-width:none;border:0}th,td{padding:2px 4px}tr{break-inside:avoid}thead{display:table-header-group}}
</style>
        <xsl:call-template name="hook-css"/>
  </xsl:template>

  <!-- ============================================================ HELPERS -->
  <xsl:template name="meta">
    <xsl:param name="label"/>
    <xsl:param name="value"/>
    <div><dt><xsl:value-of select="$label"/></dt><dd><xsl:choose><xsl:when test="normalize-space($value) != ''"><xsl:value-of select="$value"/></xsl:when><xsl:otherwise>–</xsl:otherwise></xsl:choose></dd></div>
  </xsl:template>

  <xsl:template name="sumrow">
    <xsl:param name="label"/>
    <xsl:param name="v"/>
    <xsl:if test="$v"><tr><td class="l"><xsl:value-of select="$label"/></td><td><xsl:call-template name="amt"><xsl:with-param name="v" select="$v"/></xsl:call-template></td></tr></xsl:if>
  </xsl:template>

  <!-- Amount: 2 decimals in the number format of the language; falls back to the raw value -->
  <xsl:template name="amt">
    <xsl:param name="v"/>
    <xsl:choose>
      <xsl:when test="string(number($v)) != 'NaN'"><xsl:value-of select="format-number(number($v), '#[[grp]]##0[[dec]]00', 'loc')"/></xsl:when>
      <xsl:otherwise><xsl:value-of select="$v"/></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Unit price: at least 2, up to 6 decimals -->
  <xsl:template name="price">
    <xsl:param name="v"/>
    <xsl:choose>
      <xsl:when test="string(number($v)) != 'NaN'"><xsl:value-of select="format-number(number($v), '#[[grp]]##0[[dec]]00####', 'loc')"/></xsl:when>
      <xsl:otherwise><xsl:value-of select="$v"/></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Quantity: no trailing zeros -->
  <xsl:template name="num">
    <xsl:param name="v"/>
    <xsl:choose>
      <xsl:when test="string(number($v)) != 'NaN'"><xsl:value-of select="format-number(number($v), '#[[grp]]##0[[dec]]######', 'loc')"/></xsl:when>
      <xsl:otherwise><xsl:value-of select="$v"/></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="rate">
    <xsl:param name="v"/>
    <xsl:if test="string(number($v)) != 'NaN'"><xsl:value-of select="format-number(number($v), '0[[dec]]####', 'loc')"/>[[pct]]</xsl:if>
  </xsl:template>

  <!-- Date: format 102 (CCYYMMDD) and 610 (CCYYMM); others are shown as is -->
  <xsl:template name="date">
    <xsl:param name="d"/>
    <xsl:variable name="s" select="normalize-space($d)"/>
    <xsl:choose>
      <xsl:when test="string-length($s) = 8 and string(number($s)) != 'NaN'"><xsl:value-of select="concat(substring($s, 7, 2), '[[datesep]]', substring($s, 5, 2), '[[datesep]]', substring($s, 1, 4))"/></xsl:when>
      <xsl:when test="string-length($s) = 10 and substring($s, 5, 1) = '-' and substring($s, 8, 1) = '-'"><xsl:value-of select="concat(substring($s, 9, 2), '[[datesep]]', substring($s, 6, 2), '[[datesep]]', substring($s, 1, 4))"/></xsl:when>
      <xsl:when test="string-length($s) = 6 and string(number($s)) != 'NaN'"><xsl:value-of select="concat(substring($s, 5, 2), '[[datesep]]', substring($s, 1, 4))"/></xsl:when>
      <xsl:otherwise><xsl:value-of select="$s"/></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Size of an embedded (base64) file from its text length: 4 characters = 3 bytes -->
  <xsl:template name="filesize">
    <xsl:param name="b64"/>
    <xsl:variable name="bytes" select="floor($b64 * 3 div 4)"/>
    <xsl:choose>
      <xsl:when test="$bytes &lt; 1024"><xsl:value-of select="format-number($bytes, '#[[grp]]##0', 'loc')"/> B</xsl:when>
      <xsl:when test="$bytes &lt; 1048576"><xsl:value-of select="format-number(ceiling($bytes div 1024), '#[[grp]]##0', 'loc')"/> [[kb]]</xsl:when>
      <xsl:otherwise><xsl:value-of select="format-number($bytes div 1048576, '#[[grp]]##0[[dec]]0', 'loc')"/> [[mb]]</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Insert a space after each comma so long reference lists can wrap -->
  <xsl:template name="commas">
    <xsl:param name="s"/>
    <xsl:choose>
      <xsl:when test="contains($s, ',')">
        <xsl:value-of select="concat(substring-before($s, ','), ', ')"/>
        <xsl:call-template name="commas"><xsl:with-param name="s" select="normalize-space(substring-after($s, ','))"/></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="$s"/></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Payment terms text. XRechnung writes cash discount / late interest as
       lines "#SKONTO#TAGE=14#PROZENT=2.00#[BASISBETRAG=100.00#]" and
       "#VERZUG#TAGE=..#PROZENT=..#"; they are shown as readable sentences,
       any other text as is. -->
  <xsl:template name="terms">
    <xsl:param name="s"/>
    <xsl:variable name="bs" select="substring-before($s, '#SKONTO#')"/>
    <xsl:variable name="bv" select="substring-before($s, '#VERZUG#')"/>
    <xsl:choose>
      <xsl:when test="contains($s, '#SKONTO#') or contains($s, '#VERZUG#')">
        <xsl:variable name="isS" select="contains($s, '#SKONTO#') and (not(contains($s, '#VERZUG#')) or string-length($bs) &lt; string-length($bv))"/>
        <xsl:variable name="pre">
          <xsl:choose><xsl:when test="$isS"><xsl:value-of select="$bs"/></xsl:when><xsl:otherwise><xsl:value-of select="$bv"/></xsl:otherwise></xsl:choose>
        </xsl:variable>
        <xsl:variable name="after">
          <xsl:choose><xsl:when test="$isS"><xsl:value-of select="substring-after($s, '#SKONTO#')"/></xsl:when><xsl:otherwise><xsl:value-of select="substring-after($s, '#VERZUG#')"/></xsl:otherwise></xsl:choose>
        </xsl:variable>
        <!-- entry = rest of the line, cut before a following #SKONTO# / #VERZUG# -->
        <xsl:variable name="line">
          <xsl:choose><xsl:when test="contains($after, '&#10;')"><xsl:value-of select="substring-before($after, '&#10;')"/></xsl:when><xsl:otherwise><xsl:value-of select="$after"/></xsl:otherwise></xsl:choose>
        </xsl:variable>
        <xsl:variable name="cut">
          <xsl:choose>
            <xsl:when test="contains($line, 'SKONTO#')"><xsl:value-of select="substring-before($line, 'SKONTO#')"/></xsl:when>
            <xsl:when test="contains($line, 'VERZUG#')"><xsl:value-of select="substring-before($line, 'VERZUG#')"/></xsl:when>
            <xsl:otherwise><xsl:value-of select="$line"/></xsl:otherwise>
          </xsl:choose>
        </xsl:variable>
        <xsl:variable name="entry" select="string($cut)"/>
        <xsl:variable name="rest" select="substring($after, string-length($entry) + 1)"/>
        <xsl:if test="normalize-space(translate($pre, '#', ' ')) != ''"><p class="note"><xsl:value-of select="normalize-space($pre)"/></p></xsl:if>
        <xsl:variable name="tage" select="substring-before(substring-after($entry, 'TAGE='), '#')"/>
        <xsl:variable name="proz" select="substring-before(substring-after($entry, 'PROZENT='), '#')"/>
        <xsl:variable name="basis" select="substring-before(substring-after($entry, 'BASISBETRAG='), '#')"/>
        <p>
          <xsl:choose>
            <xsl:when test="string(number($tage)) != 'NaN' and string(number($proz)) != 'NaN'">
              <small><xsl:choose><xsl:when test="$isS">[[cash-discount]][[:]]</xsl:when><xsl:otherwise>[[late-interest]][[:]]</xsl:otherwise></xsl:choose></small>
              <xsl:call-template name="rate"><xsl:with-param name="v" select="$proz"/></xsl:call-template>
              <xsl:choose>
                <xsl:when test="$isS"> [[within]] <xsl:value-of select="number($tage)"/> [[days]]</xsl:when>
                <xsl:otherwise> [[from]] <xsl:value-of select="number($tage)"/> [[days-after-due]]</xsl:otherwise>
              </xsl:choose>
              <xsl:if test="string(number($basis)) != 'NaN'"> ([[base-amount]] <xsl:call-template name="amt"><xsl:with-param name="v" select="$basis"/></xsl:call-template>)</xsl:if>
            </xsl:when>
            <xsl:otherwise><xsl:choose><xsl:when test="$isS">#SKONTO#</xsl:when><xsl:otherwise>#VERZUG#</xsl:otherwise></xsl:choose><xsl:value-of select="normalize-space($entry)"/></xsl:otherwise>
          </xsl:choose>
        </p>
        <xsl:if test="normalize-space(translate($rest, '#', ' ')) != ''">
          <xsl:call-template name="terms"><xsl:with-param name="s" select="concat(substring('#', 1, number(starts-with($rest, 'SKONTO#') or starts-with($rest, 'VERZUG#'))), $rest)"/></xsl:call-template>
        </xsl:if>
      </xsl:when>
      <xsl:when test="normalize-space($s) != ''"><p class="note"><xsl:value-of select="normalize-space($s)"/></p></xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="doc-title">
    <xsl:param name="code"/>
    <xsl:choose>
      <xsl:when test="$code = '381' or $code = '261' or $code = '262' or $code = '296' or $code = '308' or $code = '396' or $code = '420' or $code = '458' or $code = '532'">[[dt-credit-note]]</xsl:when>
      <xsl:when test="$code = '384'">[[dt-corrected]]</xsl:when>
      <xsl:when test="$code = '326'">[[dt-partial]]</xsl:when>
      <xsl:when test="$code = '386'">[[dt-prepayment]]</xsl:when>
      <xsl:when test="$code = '389'">[[dt-self-billed]]</xsl:when>
      <xsl:when test="$code = '875'">[[dt-875]]</xsl:when>
      <xsl:when test="$code = '876'">[[dt-876]]</xsl:when>
      <xsl:when test="$code = '877'">[[dt-877]]</xsl:when>
      <xsl:otherwise>[[dt-invoice]]</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="vatcat">
    <xsl:param name="c"/>
    <xsl:value-of select="$c"/>
    <xsl:choose>
      <xsl:when test="$c = 'S'"> – [[vc-S]]</xsl:when>
      <xsl:when test="$c = 'Z'"> – [[vc-Z]]</xsl:when>
      <xsl:when test="$c = 'E'"> – [[vc-E]]</xsl:when>
      <xsl:when test="$c = 'AE'"> – [[vc-AE]]</xsl:when>
      <xsl:when test="$c = 'K'"> – [[vc-K]]</xsl:when>
      <xsl:when test="$c = 'G'"> – [[vc-G]]</xsl:when>
      <xsl:when test="$c = 'O'"> – [[vc-O]]</xsl:when>
      <xsl:when test="$c = 'L'"> – [[vc-L]]</xsl:when>
      <xsl:when test="$c = 'M'"> – IPSI (Ceuta/Melilla)</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="means">
    <xsl:param name="c"/>
    <xsl:value-of select="$c"/>
    <xsl:choose>
      <xsl:when test="$c = '1'"> – [[pm-1]]</xsl:when>
      <xsl:when test="$c = '10'"> – [[pm-10]]</xsl:when>
      <xsl:when test="$c = '20'"> – [[pm-20]]</xsl:when>
      <xsl:when test="$c = '30'"> – [[pm-30]]</xsl:when>
      <xsl:when test="$c = '31'"> – [[pm-30]]</xsl:when>
      <xsl:when test="$c = '42'"> – [[pm-42]]</xsl:when>
      <xsl:when test="$c = '48'"> – [[pm-48]]</xsl:when>
      <xsl:when test="$c = '49'"> – [[pm-49]]</xsl:when>
      <xsl:when test="$c = '54'"> – [[pm-54]]</xsl:when>
      <xsl:when test="$c = '55'"> – [[pm-55]]</xsl:when>
      <xsl:when test="$c = '57'"> – [[pm-57]]</xsl:when>
      <xsl:when test="$c = '58'"> – [[pm-58]]</xsl:when>
      <xsl:when test="$c = '59'"> – [[pm-59]]</xsl:when>
      <xsl:when test="$c = '68'"> – [[pm-68]]</xsl:when>
      <xsl:when test="$c = '97'"> – [[pm-97]]</xsl:when>
      <xsl:when test="$c = 'ZZZ'"> – [[pm-ZZZ]]</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="unit">
    <xsl:param name="c"/>
    <xsl:choose>
      <xsl:when test="$c = 'H87' or $c = 'C62' or $c = 'EA' or $c = 'XPP' or $c = 'PCE'">[[u-pcs]]</xsl:when>
      <xsl:when test="$c = 'KGM'">kg</xsl:when>
      <xsl:when test="$c = 'GRM'">g</xsl:when>
      <xsl:when test="$c = 'TNE'">t</xsl:when>
      <xsl:when test="$c = 'MTR'">m</xsl:when>
      <xsl:when test="$c = 'KMT'">km</xsl:when>
      <xsl:when test="$c = 'MTK'">m²</xsl:when>
      <xsl:when test="$c = 'MTQ'">m³</xsl:when>
      <xsl:when test="$c = 'LTR'">l</xsl:when>
      <xsl:when test="$c = 'HUR'">[[u-hour]]</xsl:when>
      <xsl:when test="$c = 'MIN'">[[u-min]]</xsl:when>
      <xsl:when test="$c = 'DAY'">[[u-day]]</xsl:when>
      <xsl:when test="$c = 'WEE'">[[u-week]]</xsl:when>
      <xsl:when test="$c = 'MON'">[[u-month]]</xsl:when>
      <xsl:when test="$c = 'ANN'">[[u-year]]</xsl:when>
      <xsl:when test="$c = 'SET'">[[u-set]]</xsl:when>
      <xsl:when test="$c = 'PR'">[[u-pair]]</xsl:when>
      <xsl:when test="$c = 'LS'">[[u-lump]]</xsl:when>
      <xsl:when test="$c = 'KWH'">kWh</xsl:when>
      <xsl:otherwise><xsl:value-of select="$c"/></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

</xsl:stylesheet>
