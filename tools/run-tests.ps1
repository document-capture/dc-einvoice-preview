<#
  Runs every test XML through every language stylesheet of its format in both
  Document Capture engines and checks that the preview is produced and identical.

    tests\<format>\*.xml   ->  dist\<format>-preview-<lang>.xsl  (build first: python build.py)

  Per file and language:
    1. Saxon HE 9.9.1.4 (DC conversion service), one step, stylesheet uploaded as .xsl
    2. Saxon, two steps (same file as main and secondary) -> must equal step 1
       (German only: passing HTML through does not depend on the language)
    3. .NET XslCompiledTransform (in-BC route)
  Checks: no error, preview rendered (<main>), output is well-formed XML, no
  self-closed non-void HTML element, same visible text in Saxon and .NET, no text
  placeholder [[...]] left, and (not German) no German label in headings, table
  headers or field labels.

  Usage: .\tools\run-tests.ps1 [-Format cii] [-Lang en] [-Extra C:\more\xml\folder] [-Quick]
         -Quick skips the Saxon two-step run.
  Writes out\report.md and out\<format>\<lang>\<name>.html. Exit code 1 if any file fails.
#>
param([string] $Format, [string] $Lang, [string[]] $Extra = @(), [switch] $Quick)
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

# German texts per key (to detect German labels in other languages)
$texts = Import-Csv (Join-Path $root 'src\i18n\texts.tsv') -Delimiter "`t" -Encoding UTF8
function Get-GermanLabels([string] $lang) {
  $set = New-Object 'System.Collections.Generic.HashSet[string]'
  foreach ($t in $texts) { if ($t.de.Length -ge 4 -and $t.de -ne $t.$lang) { [void]$set.Add($t.de) } }
  return ,$set
}
# Text of headings, table headers and field labels, without " (EUR)" / " (3)"
function Get-Labels([string] $html) {
  [regex]::Matches($html, '<(h2|th|dt|caption)\b[^>]*>(.*?)</\1>') | ForEach-Object {
    $t = [Net.WebUtility]::HtmlDecode([regex]::Replace($_.Groups[2].Value, '<[^>]+>', '')).Trim()
    ($t -replace '\s*\(.*$', '').Trim()
  }
}

# Format of a file: its folder name if there is a stylesheet for it, else its root element
function Get-DcFormat([IO.FileInfo] $f) {
  $fmt = $f.Directory.Name
  if (Get-ChildItem (Join-Path $root 'dist') -Filter "$fmt-preview-??.xsl" -ErrorAction SilentlyContinue) { return $fmt }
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
  # language files only: <format>-preview-<two-letter language>.xsl
  $sheets = @(Get-ChildItem (Join-Path $root 'dist') -Filter "$fmt-preview-??.xsl" | Where-Object { -not $Lang -or $_.BaseName -eq "$fmt-preview-$Lang" })
  if (-not $sheets) { Write-Warning "dist\$fmt-preview-??.xsl missing - run python build.py"; $failed++; continue }
  foreach ($sheet in $sheets) {
    $sl = $sheet.BaseName.Split('-')[-1]
    $german = Get-GermanLabels $sl
    $xslBytes = [IO.File]::ReadAllBytes($sheet.FullName)
    $net = New-DcXslt10 $sheet.FullName
    $outDir = Join-Path $outRoot "$fmt\$sl"; New-Item -ItemType Directory -Force $outDir | Out-Null
    foreach ($f in ($g.Group | ForEach-Object { $_.F })) {
      $total++; $problems = @(); $sw = [Diagnostics.Stopwatch]::StartNew()
      $xml = [IO.File]::ReadAllBytes($f.FullName)
      $sx = $null; $nt = $null
      try { $sx = Get-Text (Invoke-DcSaxonStep $xslBytes $sheet.Name $xml) } catch { $problems += "Saxon: $($_.Exception.Message)" }
      $tSaxon = $sw.ElapsedMilliseconds
      if ($sx -and -not $Quick -and $sl -eq 'de') {
        try {
          $step2 = Get-Text (Invoke-DcSaxonStep $xslBytes $sheet.Name $utf8.GetBytes($sx))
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
      if ($nt) {
        $m = [regex]::Match($nt, '\[\[[^\]]+\]\]')
        if ($m.Success) { $problems += "text placeholder left: $($m.Value)" }
        if ($sl -ne 'de') {
          $hits = @(Get-Labels $nt | Where-Object { $german.Contains($_) } | Select-Object -Unique)
          if ($hits) { $problems += "German label in $sl output: $($hits -join ', ')" }
        }
      }
      if ($sx -and $nt -and (Get-VisibleText $sx) -ne (Get-VisibleText $nt)) { $problems += 'Saxon and .NET text differ' }
      if ($nt) { [IO.File]::WriteAllText((Join-Path $outDir ($f.BaseName + '.html')), $nt, $utf8) }
      $ok = $problems.Count -eq 0
      if (-not $ok) { $failed++ }
      $rows += [pscustomobject]@{ Format = $fmt; Lang = $sl; File = $f.Name; KB = [math]::Round($f.Length / 1KB); Saxon = $tSaxon; Net = $tNet; Result = $(if ($ok) { 'OK' } else { 'FAIL: ' + ($problems -join '; ') }) }
      Write-Output ("{0,-4} {1,-3} {2,-52} saxon {3,5} ms  .net {4,5} ms  {5}" -f $fmt, $sl, $f.Name, $tSaxon, $tNet, $rows[-1].Result)
    }
  }
}
$md = @("# Test report $(Get-Date -Format 'yyyy-MM-dd HH:mm')", '', "$($total - $failed) of $total runs OK (file x language)", '',
        '| Format | Lang | File | KB | Saxon ms | .NET ms | Result |', '|---|---|---|---|---|---|---|')
$md += $rows | ForEach-Object { "| $($_.Format) | $($_.Lang) | $($_.File) | $($_.KB) | $($_.Saxon) | $($_.Net) | $($_.Result) |" }
[IO.File]::WriteAllLines((Join-Path $outRoot 'report.md'), $md, $utf8)
Write-Output "`n$($total - $failed) of $total OK - report: out\report.md"
if ($failed) { exit 1 } else { exit 0 }
