<?xml version="1.0" encoding="UTF-8"?>
<!--
  Step 2 of Document Capture templates whose code contains "XRECH".
  BC (CDC Document.CreateDocumentHtml) always runs a second conversion with the
  hard-coded file name xrechnung-html.xsl from the uploaded stylesheet package,
  on the HTML that step 1 produced. The preview is complete after step 1, so
  this file only copies its input unchanged. It must be in every zip package.
-->
<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
  <xsl:output method="xml" encoding="UTF-8" indent="no" omit-xml-declaration="yes"/>
  <xsl:template match="/">
    <xsl:copy-of select="/node()"/>
  </xsl:template>
</xsl:stylesheet>
