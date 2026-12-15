$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSHOME 'Modules\Microsoft.PowerShell.Utility\Microsoft.PowerShell.Utility.psd1') -ErrorAction Stop
Import-Module (Join-Path $PSHOME 'Modules\Microsoft.PowerShell.Archive\Microsoft.PowerShell.Archive.psd1') -ErrorAction Stop
$project = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$source = Join-Path $project 'extension'
$dist = Join-Path $project 'dist'
$metadata = Get-Content -LiteralPath (Join-Path $project 'package.json') -Raw | ConvertFrom-Json
$version = $metadata.version
if ($version -notmatch '^\d+\.\d+\.\d+$') { throw 'Expected a stable semantic version in package.json.' }
[xml]$manifest = Get-Content -LiteralPath (Join-Path $source 'CSXS\manifest.xml') -Raw -Encoding UTF8
if ($manifest.ExtensionManifest.ExtensionBundleVersion -ne $version -or $manifest.ExtensionManifest.ExtensionList.Extension.Version -ne $version) {
  throw 'package.json and CEP manifest versions must match.'
}
$name = "illustrator-translator-$version-windows"
$stage = [System.IO.Path]::GetFullPath((Join-Path $dist $name))
$distFull = [System.IO.Path]::GetFullPath($dist)
if (-not $stage.StartsWith($distFull + [System.IO.Path]::DirectorySeparatorChar, [System.StringComparison]::OrdinalIgnoreCase)) {
  throw 'Package stage must be inside dist.'
}
$zip = Join-Path $dist ($name + '.zip')
$files = @(
  'CSXS\manifest.xml',
  'index.html',
  'css\panel.css',
  'host\bootstrap.jsx',
  'js\bridge.js',
  'js\panel.js',
  'js\core\job.js',
  'js\core\provider.js',
  'js\core\profiles.js',
  'js\core\key-vault.js',
  'js\core\segments.js',
  'js\core\translation.js'
)
New-Item -ItemType Directory -Path $dist -Force | Out-Null
if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
New-Item -ItemType Directory -Path (Join-Path $stage 'extension') -Force | Out-Null
foreach ($relative in $files) {
  $from = Join-Path $source $relative
  if (-not (Test-Path -LiteralPath $from -PathType Leaf)) { throw "Missing extension file: $relative" }
  $to = Join-Path (Join-Path $stage 'extension') $relative
  New-Item -ItemType Directory -Path (Split-Path -Parent $to) -Force | Out-Null
  Copy-Item -LiteralPath $from -Destination $to
}
Copy-Item -LiteralPath (Join-Path $project 'packaging\install.ps1') -Destination (Join-Path $stage 'install.ps1')
Copy-Item -LiteralPath (Join-Path $project 'packaging\USAGE.md') -Destination (Join-Path $stage 'USAGE.md')
Copy-Item -LiteralPath (Join-Path $project 'CHANGELOG.md') -Destination (Join-Path $stage 'CHANGELOG.md')
Compress-Archive -LiteralPath $stage -DestinationPath $zip -CompressionLevel Optimal -Force
$checksum = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLowerInvariant()
$sumPath = Join-Path $dist 'SHA256SUMS.txt'
[IO.File]::WriteAllText($sumPath, "$checksum  $name.zip`n", [Text.Encoding]::ASCII)
Write-Output "Package: $zip"
Write-Output "SHA256: $checksum"
Write-Output "Checksums: $sumPath"
