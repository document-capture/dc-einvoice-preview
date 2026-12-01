<#
  Runs every test XML of every format through both Document Capture engines and
  checks that the preview is produced and identical.

    tests\<format>\*.xml   ->  dist\<format>-preview.xsl  (build first: python build.py)

  Per file:
    1. Saxon HE 9.9.1.4 (DC conversion service), one step, stylesheet uploaded as .xsl
    2. Saxon, two steps (same file as main and secondary) -> must equal step 1
    3. .NET XslCompiledTransform (in-BC route)
  Checks: no error, preview rendered (<main>), output is well-formed XML, no
  self-closed non-void HTML element, same visible text in Saxon and .NET.

  Usage: .\tools\run-tests.ps1 [-Format cii] [-Extra C:\more\xml\folder] [-Quick]
         -Quick skips the Saxon two-step run.
  Writes out\report.md and out\<format>\<name>.html. Exit code 1 if any file fails.
#>
param([string] $Format, [string[]] $Extra = @(), [switch] $Quick)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'DcEngines.ps1')
$root = Split-Path $PSScriptRoot -Parent
$outRoot = Join-Path $root 'out'
New-Item -ItemType Directory -Force $outRoot | Out-Null

$voidRe = '<(?!(?:meta|br|hr|img|input|link|col|wbr|td|th)\b)([a-zA-Z][\w-]*)\b[^<>]*/>'
function Get-VisibleText([string] $html) {
  $h = [regex]::Replace($html, '(?s)<head>.*?</head>', '')
  $h = [regex]::Replace($h, '<[^>]+>', "`n")
  $h = [Net.WebUtility]::HtmlDecode($h)
  (($h -split "`n") | ForEach-Object { $_.Trim() } | Where-Object { $_ }) -join "`n"
}
$utf8 = New-Object Text.UTF8Encoding($false)
function Get-Text([byte[]] $b) { $utf8.GetString($b).TrimStart([char]0xFEFF) }

# Format of a file: its folder name if dist\<folder>-preview.xsl exists, else its root element
function Get-DcFormat([IO.FileInfo] $f) {
  $fmt = $f.Directory.Name
  if (Test-Path (Join-Path $root "dist\$fmt-preview.xsl")) { return $fmt }
  $r = [Xml.XmlReader]::Create($f.FullName, (New-Object Xml.XmlReaderSettings -Property @{ DtdProcessing = 'Ignore' }))
  try { [void]$r.MoveToContent(); $n = $r.LocalName; if ($n -eq 'StandardBusinessDocument') { [void]$r.ReadToFollowing('Invoice', 'urn:oasis:names:specification:ubl:schema:xsd:Invoice-2') ; $n = 'Invoice' } } finally { $r.Close() }
  switch ($n) { 'CrossIndustryInvoice' { 'cii' } 'Invoice' { 'ubl' } 'CreditNote' { 'ubl' } default { $null } }
}
$all = @(Get-ChildItem (Join-Path $root 'tests') -Directory | ForEach-Object { Get-ChildItem $_.FullName -Filter *.xml }) + @($Extra | ForEach-Object { Get-ChildItem $_ -Filter *.xml })
$groups = $all | ForEach-Object { [pscustomobject]@{ F = $_; Fmt = (Get-DcFormat $_) } } | Where-Object { -not $Format -or $_.Fmt -eq $Format } | Group-Object Fmt
$rows = @(); $failed = 0; $total = 0
foreach ($g in $groups) {
  $fmt = $g.Name
  if (-not $fmt) { $g.Group | ForEach-Object { Write-Warning "$($_.F.Name): unknown format, skipped" }; continue }
  $xsl = Join-Path $root "dist\$fmt-preview.xsl"
  if (-not (Test-Path $xsl)) { Write-Warning "dist\$fmt-preview.xsl missing - run python build.py"; $failed++; continue }
  $xslBytes = [IO.File]::ReadAllBytes($xsl)
  $net = New-DcXslt10 $xsl
  $outDir = Join-Path $outRoot $fmt; New-Item -ItemType Directory -Force $outDir | Out-Null
  $files = $g.Group | ForEach-Object { $_.F }
  foreach ($f in $files) {
    $total++; $problems = @(); $sw = [Diagnostics.Stopwatch]::StartNew()
    $xml = [IO.File]::ReadAllBytes($f.FullName)
    $sx = $null; $nt = $null
    try { $sx = Get-Text (Invoke-DcSaxonStep $xslBytes "$fmt-preview.xsl" $xml) } catch { $problems += "Saxon: $($_.Exception.Message)" }
    $tSaxon = $sw.ElapsedMilliseconds
    if ($sx -and -not $Quick) {
      try {
        $step2 = Get-Text (Invoke-DcSaxonStep $xslBytes "$fmt-preview.xsl" $utf8.GetBytes($sx))
        if ((Get-VisibleText $step2) -ne (Get-VisibleText $sx)) { $problems += 'two-step result differs from one step' }
      } catch { $problems += "Saxon step 2: $($_.Exception.Message)" }
    }
    $sw.Restart()
    try { $nt = Get-Text (Invoke-DcXslt10 $net $xml) } catch { $problems += ".NET: $($_.Exception.Message)" }
    $tNet = $sw.ElapsedMilliseconds
    foreach ($pair in @(@('Saxon', $sx), @('.NET', $nt))) {
      $name, $html = $pair
      if (-not $html) { continue }
      if ($html -notmatch '<main>') { $problems += "${name}: no preview rendered" }
      try { [void]([xml]$html) } catch { $problems += "${name}: output not well-formed XML" }
      $m = [regex]::Match($html, $voidRe)
      if ($m.Success) { $problems += "${name}: self-closed element $($m.Value)" }
    }
    if ($sx -and $nt -and (Get-VisibleText $sx) -ne (Get-VisibleText $nt)) { $problems += 'Saxon and .NET text differ' }
    if ($nt) { [IO.File]::WriteAllText((Join-Path $outDir ($f.BaseName + '.html')), $nt, $utf8) }
    $ok = $problems.Count -eq 0
    if (-not $ok) { $failed++ }
    $rows += [pscustomobject]@{ Format = $fmt; File = $f.Name; KB = [math]::Round($f.Length / 1KB); Saxon = $tSaxon; Net = $tNet; Result = $(if ($ok) { 'OK' } else { 'FAIL: ' + ($problems -join '; ') }) }
    Write-Output ("{0,-4} {1,-55} saxon {2,5} ms  .net {3,5} ms  {4}" -f $fmt, $f.Name, $tSaxon, $tNet, $rows[-1].Result)
  }
}
$md = @("# Test report $(Get-Date -Format 'yyyy-MM-dd HH:mm')", '', "$($total - $failed) of $total files OK", '',
        '| Format | File | KB | Saxon ms | .NET ms | Result |', '|---|---|---|---|---|---|')
$md += $rows | ForEach-Object { "| $($_.Format) | $($_.File) | $($_.KB) | $($_.Saxon) | $($_.Net) | $($_.Result) |" }
[IO.File]::WriteAllLines((Join-Path $outRoot 'report.md'), $md, $utf8)
Write-Output "`n$($total - $failed) of $total OK - report: out\report.md"
if ($failed) { exit 1 } else { exit 0 }
