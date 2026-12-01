<#
  Local mirror of the Document Capture conversion service (Continia Online; the same
  conversion is done on-prem by the DC FileAPI PTE, XmlServices.TransformFromStream).
  Production engine (probe 2026-11-30): Saxon HE 9.9.1.4 (.NET, IKVM) -> same DLLs in saxon-he-9.9.1.4\.

  Each step runs like one call of the conversion service: new temp folder, zip extracted (or single
  file written under the main name), main stylesheet compiled from file, source
  parsed from file, Xslt30Transformer.ApplyTemplates to a Serializer.
  Two-step templates (XRech-CII) call it twice; the output of step 1 is the XML of step 2.

  Usage:
    .\dc-transform.ps1 -Stylesheet pkg.zip -Main cii-xr.xsl [-Secondary xrechnung-html.xsl] -Xml in.xml -Out out.html
  Exit code 0 = success, 1 = failure (message on stderr).
#>
param(
  [Parameter(Mandatory)] [string] $Stylesheet,
  [Parameter(Mandatory)] [string] $Main,
  [string] $Secondary,
  [Parameter(Mandatory)] [string] $Xml,
  [Parameter(Mandatory)] [string] $Out
)
$ErrorActionPreference = 'Stop'
$lib = Join-Path $PSScriptRoot 'saxon-he-9.9.1.4'
Add-Type -Path (Join-Path $lib 'saxon9he-api.dll')

function Invoke-DcStep([byte[]] $styleBytes, [string] $mainName, [byte[]] $xmlBytes) {
  $work = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
  [void](New-Item -ItemType Directory $work)
  try {
    $xmlPath = Join-Path $work 'source.xml'
    [IO.File]::WriteAllBytes($xmlPath, $xmlBytes)
    $proc = New-Object Saxon.Api.Processor($false)
    $src = $proc.NewDocumentBuilder().Build([Uri]$xmlPath)
    $comp = $proc.NewXsltCompiler()
    $isZip = $styleBytes.Length -ge 4 -and $styleBytes[0] -eq 0x50 -and $styleBytes[1] -eq 0x4B
    if ($isZip) {
      Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
      $zipPath = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString() + '.zip')
      [IO.File]::WriteAllBytes($zipPath, $styleBytes)
      try { [IO.Compression.ZipFile]::ExtractToDirectory($zipPath, $work) } finally { Remove-Item $zipPath }
    } else {
      [IO.File]::WriteAllBytes((Join-Path $work $mainName), $styleBytes)
    }
    $mainPath = Join-Path $work $mainName
    if (-not (Test-Path $mainPath)) { throw "Main stylesheet '$mainName' not found in package" }
    $errs = New-Object 'System.Collections.Generic.List[Saxon.Api.StaticError]'
    $comp.ErrorList = $errs
    try { $exe = $comp.Compile([Uri]$mainPath) }
    catch {
      $msg = ($errs | ForEach-Object { "  line $($_.LineNumber): $($_.Message)" }) -join "`n"
      throw "Compile error in ${mainName}:`n$msg`n$($_.Exception.InnerException.Message)"
    }
    $t = $exe.Load30()
    $t.GlobalContextItem = $src
    $ms = New-Object IO.MemoryStream
    $ser = $proc.NewSerializer($ms)
    $t.ApplyTemplates($src, $ser)
    return ,$ms.ToArray()
  } finally {
    Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
  }
}

try {
  $sw = [Diagnostics.Stopwatch]::StartNew()
  $style = [IO.File]::ReadAllBytes((Resolve-Path $Stylesheet))
  $result = Invoke-DcStep $style $Main ([IO.File]::ReadAllBytes((Resolve-Path $Xml)))
  if ($Secondary) { $result = Invoke-DcStep $style $Secondary $result }
  [IO.File]::WriteAllBytes($Out, $result)
  Write-Output ("OK  {0,7} ms  {1}" -f $sw.ElapsedMilliseconds, $Out)
  exit 0
} catch {
  $e = $_.Exception; $m = $e.Message
  while ($e.InnerException) { $e = $e.InnerException; $m += "`n  " + $e.Message }
  [Console]::Error.WriteLine("FAIL  $m")
  exit 1
}
