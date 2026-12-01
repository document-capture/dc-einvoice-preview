<#
  Downloads Saxon-HE 9.9.1.4 (.NET, NuGet) – the engine of the Document Capture
  conversion service in Continia Online – into tools\saxon-he-9.9.1.4. Needed once per machine / CI run.
#>
$ErrorActionPreference = 'Stop'
$target = Join-Path $PSScriptRoot 'saxon-he-9.9.1.4'
if (Test-Path (Join-Path $target 'saxon9he-api.dll')) { Write-Output "Saxon already present: $target"; exit 0 }
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('saxon-' + [guid]::NewGuid())
New-Item -ItemType Directory $tmp | Out-Null
try {
  $pkg = Join-Path $tmp 'saxon.zip'
  Invoke-WebRequest 'https://api.nuget.org/v3-flatcontainer/saxon-he/9.9.1.4/saxon-he.9.9.1.4.nupkg' -OutFile $pkg -UseBasicParsing
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  [IO.Compression.ZipFile]::ExtractToDirectory($pkg, (Join-Path $tmp 'x'))
  New-Item -ItemType Directory -Force $target | Out-Null
  Copy-Item (Join-Path $tmp 'x\lib\net40\*.dll') $target
  Write-Output "Saxon-HE 9.9.1.4 installed: $target"
} finally { Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue }
