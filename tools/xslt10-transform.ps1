<#
  Local mirror of an in-BC XSLT 1.0 transformation (.NET XslCompiledTransform),
  as used by BC's XML DOM Management / DotNet_XslCompiledTransform.
  Strict settings like BC: XsltSettings.Default (no document(), no msxsl:script),
  no resolver for imports, DTDs prohibited.

  Usage: .\xslt10-transform.ps1 -Xsl preview.xsl -Xml in.xml -Out out.html
  Exit code 0 = success, 1 = failure (message on stderr).
#>
param(
  [Parameter(Mandatory)] [string] $Xsl,
  [Parameter(Mandatory)] [string] $Xml,
  [Parameter(Mandatory)] [string] $Out
)
$ErrorActionPreference = 'Stop'
try {
  $sw = [Diagnostics.Stopwatch]::StartNew()
  $rs = New-Object System.Xml.XmlReaderSettings
  $rs.DtdProcessing = [System.Xml.DtdProcessing]::Prohibit
  $rs.XmlResolver = $null

  $t = New-Object System.Xml.Xsl.XslCompiledTransform
  $xr = [System.Xml.XmlReader]::Create((Resolve-Path $Xsl).Path, $rs)
  try { $t.Load($xr, [System.Xml.Xsl.XsltSettings]::Default, $null) } finally { $xr.Close() }
  $compileMs = $sw.ElapsedMilliseconds

  $in = [System.Xml.XmlReader]::Create((Resolve-Path $Xml).Path, $rs)
  $fs = [IO.File]::Create($Out)
  try { $t.Transform($in, $null, $fs) } finally { $in.Close(); $fs.Close() }
  Write-Output ("OK  compile {0,5} ms  transform {1,6} ms  {2}" -f $compileMs, ($sw.ElapsedMilliseconds - $compileMs), $Out)
  exit 0
} catch {
  $e = $_.Exception; $m = $e.Message
  while ($e.InnerException) { $e = $e.InnerException; $m += "`n  " + $e.Message }
  [Console]::Error.WriteLine("FAIL  $m")
  exit 1
}
