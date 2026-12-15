param(
  [ValidatePattern('^(latest|v\d+\.\d+\.\d+)$')]
  [string]$Version = 'latest',
  [ValidateSet(9, 10, 11, 12)]
  [int]$CepMajor = 9,
  [switch]$EnableUnsigned,
  [string]$InstallRoot
)

$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSHOME 'Modules\Microsoft.PowerShell.Utility\Microsoft.PowerShell.Utility.psd1') -ErrorAction Stop
Import-Module (Join-Path $PSHOME 'Modules\Microsoft.PowerShell.Archive\Microsoft.PowerShell.Archive.psd1') -ErrorAction Stop
$repository = 'nongrujiu99/illustrator-translator'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$headers = @{ 'User-Agent' = 'Illustrator-Translator-Installer'; 'Accept' = 'application/vnd.github+json' }
$releasePath = if ($Version -eq 'latest') { 'latest' } else { "tags/$Version" }
$release = Invoke-RestMethod -Uri "https://api.github.com/repos/$repository/releases/$releasePath" -Headers $headers
if ($release.draft -or $release.prerelease -or $release.tag_name -notmatch '^v\d+\.\d+\.\d+$') {
  throw 'Expected a stable versioned release.'
}
if ($Version -ne 'latest' -and $release.tag_name -ne $Version) { throw 'Release version does not match the requested version.' }
$releaseVersion = $release.tag_name.Substring(1)
$packageName = "illustrator-translator-$releaseVersion-windows.zip"
$asset = @($release.assets | Where-Object { $_.name -eq $packageName })
$checksums = @($release.assets | Where-Object { $_.name -eq 'SHA256SUMS.txt' })
if ($asset.Count -ne 1 -or $checksums.Count -ne 1) { throw 'Release is missing its Windows package or SHA256SUMS.txt.' }
$expectedPrefix = "https://github.com/$repository/releases/download/$($release.tag_name)/"
foreach ($item in @($asset[0], $checksums[0])) {
  if (-not $item.browser_download_url.StartsWith($expectedPrefix, [StringComparison]::Ordinal)) { throw 'Unexpected release asset origin.' }
}
$temporaryRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$workspace = [IO.Path]::GetFullPath((Join-Path $temporaryRoot ('illustrator-translator-' + [Guid]::NewGuid().ToString('N'))))
if (-not $workspace.StartsWith($temporaryRoot.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
  throw 'Download directory must stay inside the system temporary directory.'
}
New-Item -ItemType Directory -Path $workspace | Out-Null
try {
  Write-Output "Downloading Illustrator Translator $($release.tag_name)..."
  $zip = Join-Path $workspace $packageName
  $sumFile = Join-Path $workspace 'SHA256SUMS.txt'
  Invoke-WebRequest -UseBasicParsing -Uri $asset[0].browser_download_url -OutFile $zip -Headers $headers
  Invoke-WebRequest -UseBasicParsing -Uri $checksums[0].browser_download_url -OutFile $sumFile -Headers $headers
  $matching = @(Get-Content -LiteralPath $sumFile | Where-Object { $_ -match ('^[a-fA-F0-9]{64}\s+\*?' + [Regex]::Escape($packageName) + '$') })
  if ($matching.Count -ne 1) { throw 'Expected exactly one package checksum.' }
  $expectedHash = ($matching[0] -split '\s+')[0]
  if ((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $expectedHash) { throw 'SHA-256 verification failed. Nothing was installed.' }
  Write-Output 'SHA-256 verified.'
  $unpacked = Join-Path $workspace 'unpacked'
  Expand-Archive -LiteralPath $zip -DestinationPath $unpacked
  $installer = Join-Path $unpacked "illustrator-translator-$releaseVersion-windows\install.ps1"
  if (-not (Test-Path -LiteralPath $installer -PathType Leaf)) { throw 'Package installer is missing.' }
  $installerArguments = @('-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File', $installer, '-CepMajor', [string]$CepMajor, '-Update')
  if ($EnableUnsigned) { $installerArguments += '-EnableUnsigned' }
  if ($InstallRoot) { $installerArguments += @('-InstallRoot', $InstallRoot) }
  & (Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe') @installerArguments
  if ($LASTEXITCODE -ne 0) { throw "Package installation failed (exit $LASTEXITCODE)." }
  Write-Output "Illustrator Translator $($release.tag_name) is ready."
} finally {
  if (Test-Path -LiteralPath $workspace) { Remove-Item -LiteralPath $workspace -Recurse -Force }
}
