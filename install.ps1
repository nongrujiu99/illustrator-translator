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
$headers = @{ 'User-Agent' = 'Illustrator-Translator-Installer' }
$checksumUrl = if ($Version -eq 'latest') { "https://github.com/$repository/releases/latest/download/SHA256SUMS.txt" } else { "https://github.com/$repository/releases/download/$Version/SHA256SUMS.txt" }
$temporaryRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$workspace = [IO.Path]::GetFullPath((Join-Path $temporaryRoot ('illustrator-translator-' + [Guid]::NewGuid().ToString('N'))))
if (-not $workspace.StartsWith($temporaryRoot.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
  throw 'Download directory must stay inside the system temporary directory.'
}
New-Item -ItemType Directory -Path $workspace | Out-Null
try {
  $sumFile = Join-Path $workspace 'SHA256SUMS.txt'
  Invoke-WebRequest -UseBasicParsing -Uri $checksumUrl -OutFile $sumFile -Headers $headers
  $matching = @(Get-Content -LiteralPath $sumFile | Where-Object { $_ -match '^[a-fA-F0-9]{64}\s+\*?illustrator-translator-\d+\.\d+\.\d+-windows\.zip$' })
  if ($matching.Count -ne 1) { throw 'Expected exactly one package checksum.' }
  $null = $matching[0] -match '^([a-fA-F0-9]{64})\s+\*?(illustrator-translator-(\d+\.\d+\.\d+)-windows\.zip)$'
  $expectedHash = $Matches[1]
  $packageName = $Matches[2]
  $releaseVersion = $Matches[3]
  if ($Version -ne 'latest' -and "v$releaseVersion" -ne $Version) { throw 'Release version does not match the requested version.' }
  Write-Output "Downloading Illustrator Translator v$releaseVersion..."
  $zip = Join-Path $workspace $packageName
  Invoke-WebRequest -UseBasicParsing -Uri "https://github.com/$repository/releases/download/v$releaseVersion/$packageName" -OutFile $zip -Headers $headers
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
  Write-Output "Illustrator Translator v$releaseVersion is ready."
} finally {
  if (Test-Path -LiteralPath $workspace) { Remove-Item -LiteralPath $workspace -Recurse -Force }
}
