<#
  Transformation engines of Document Capture, for local tests and CI. Dot-source it.

  Invoke-DcSaxonStep  - mirrors the DC conversion service (Continia Online, Saxon HE 9.9.1.4 .NET): new temp
                        folder per call, zip extracted / single file written under
                        the main name, compiled from file, source parsed from file.
  Invoke-DcXslt10     - mirrors the in-BC route (.NET XslCompiledTransform):
                        XsltSettings.Default (no document(), no script), no resolver,
                        DTD prohibited.
  Both return the output bytes or throw with the processor's message.
#>
$script:SaxonLib = Join-Path $PSScriptRoot 'saxon-he-9.9.1.4'

function Initialize-DcSaxon {
  if (-not ('Saxon.Api.Processor' -as [type])) {
    $api = Join-Path $script:SaxonLib 'saxon9he-api.dll'
    if (-not (Test-Path $api)) { throw "Saxon not found. Run tools\get-saxon.ps1 first." }
    Add-Type -Path $api
  }
}

function Invoke-DcSaxonStep([byte[]] $StyleBytes, [string] $MainName, [byte[]] $XmlBytes) {
  Initialize-DcSaxon
  $work = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
  [void](New-Item -ItemType Directory $work)
  try {
    $xmlPath = Join-Path $work 'source.xml'
    [IO.File]::WriteAllBytes($xmlPath, $XmlBytes)
    $proc = New-Object Saxon.Api.Processor($false)
    $src = $proc.NewDocumentBuilder().Build([Uri]$xmlPath)
    $comp = $proc.NewXsltCompiler()
    if ($StyleBytes.Length -ge 4 -and $StyleBytes[0] -eq 0x50 -and $StyleBytes[1] -eq 0x4B) {
      Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
      $zipPath = "$work.zip"
      [IO.File]::WriteAllBytes($zipPath, $StyleBytes)
      try { [IO.Compression.ZipFile]::ExtractToDirectory($zipPath, $work) } finally { Remove-Item $zipPath }
    } else {
      [IO.File]::WriteAllBytes((Join-Path $work $MainName), $StyleBytes)
    }
    $mainPath = Join-Path $work $MainName
    if (-not (Test-Path $mainPath)) { throw "Main stylesheet '$MainName' not found in package" }
    $errs = New-Object 'System.Collections.Generic.List[Saxon.Api.StaticError]'
    $comp.ErrorList = $errs
    try { $exe = $comp.Compile([Uri]$mainPath) }
    catch {
      $msg = ($errs | ForEach-Object { "line $($_.LineNumber): $($_.Message)" }) -join '; '
      throw "Saxon compile error in ${MainName}: $msg"
    }
    $t = $exe.Load30()
    $t.GlobalContextItem = $src
    $ms = New-Object IO.MemoryStream
    $t.ApplyTemplates($src, $proc.NewSerializer($ms))
    return ,$ms.ToArray()
  } finally {
    Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
  }
}

function New-DcXslt10([string] $XslPath) {
  $rs = New-Object System.Xml.XmlReaderSettings
  $rs.DtdProcessing = [System.Xml.DtdProcessing]::Prohibit
  $rs.XmlResolver = $null
  $t = New-Object System.Xml.Xsl.XslCompiledTransform
  $r = [System.Xml.XmlReader]::Create($XslPath, $rs)
  try { $t.Load($r, [System.Xml.Xsl.XsltSettings]::Default, $null) } finally { $r.Close() }
  return $t
}

function Invoke-DcXslt10($Transform, [byte[]] $XmlBytes) {
  $rs = New-Object System.Xml.XmlReaderSettings
  $rs.DtdProcessing = [System.Xml.DtdProcessing]::Prohibit
  $rs.XmlResolver = $null
  $in = [System.Xml.XmlReader]::Create((New-Object IO.MemoryStream(,$XmlBytes)), $rs)
  $ms = New-Object IO.MemoryStream
  try { $Transform.Transform($in, $null, $ms) } finally { $in.Close() }
  return ,$ms.ToArray()
}
