$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSHOME 'Modules\Microsoft.PowerShell.Utility\Microsoft.PowerShell.Utility.psd1') -ErrorAction Stop
Import-Module (Join-Path $PSHOME 'Modules\Microsoft.PowerShell.Archive\Microsoft.PowerShell.Archive.psd1') -ErrorAction Stop
$project = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$version = (Get-Content -LiteralPath (Join-Path $project 'package.json') -Raw | ConvertFrom-Json).version
$packageName = "illustrator-translator-$version-windows"
$zip = Join-Path $project "dist\$packageName.zip"
if (-not (Test-Path -LiteralPath $zip)) { throw 'Run npm run package first.' }
$testRoot = Join-Path $project ('tmp\install-test-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $testRoot -Force | Out-Null
Expand-Archive -LiteralPath $zip -DestinationPath (Join-Path $testRoot 'unpacked')
$package = Join-Path $testRoot "unpacked\$packageName"
$installer = Join-Path $package 'install.ps1'
$extensionId = 'com.codex.manualtranslator'
$passed = 0
function Assert-True($condition, [string]$message) {
  if (-not $condition) { throw $message }
}
function Expect-Failure([scriptblock]$operation, [string]$pattern) {
  $caught = $null
  try { & $operation | Out-Null } catch { $caught = $_.Exception.Message }
  Assert-True ($caught -and $caught -match $pattern) "Expected failure matching '$pattern', got '$caught'."
}
function Pass([string]$message) { $script:passed++; Write-Output "PASS $message" }

$sourceFiles = @(Get-ChildItem -LiteralPath (Join-Path $package 'extension') -File -Recurse)
Assert-True ($sourceFiles.Count -eq 12) 'Unexpected runtime file count.'
$archiveFiles = @(Get-ChildItem -LiteralPath $package -File -Recurse)
Assert-True ($archiveFiles.Count -eq 15) 'Unexpected package file count.'
Assert-True (-not ($archiveFiles | Where-Object { $_.Extension -in '.ai', '.pdf' -or $_.Name -like '.env*' })) 'Private files in package.'
[xml]$manifest = Get-Content -LiteralPath (Join-Path $package 'extension\CSXS\manifest.xml') -Raw -Encoding UTF8
Assert-True ($manifest.ExtensionManifest.ExtensionBundleVersion -eq $version) 'Incorrect packaged version.'
$hash = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLowerInvariant()
$sum = Get-Content -LiteralPath (Join-Path $project 'dist\SHA256SUMS.txt') -Raw
Assert-True ($sum.Trim() -eq "$hash  $packageName.zip") 'Checksum manifest mismatch.'
Pass 'release contains only runtime files, installer, guide and changelog; version and checksum match'

$installRoot = Join-Path $testRoot 'local\extensions'
& $installer -InstallRoot $installRoot | Out-Null
$destination = Join-Path $installRoot $extensionId
Assert-True (Test-Path -LiteralPath (Join-Path $destination 'index.html')) 'Fresh installation missing panel.'
Pass 'fresh offline installation to isolated directory'
Expect-Failure { & $installer -InstallRoot $installRoot } 'Already installed'
Pass 'duplicate installation requires explicit update'
[IO.File]::WriteAllText((Join-Path $destination 'index.html'), 'old version sentinel')
& $installer -InstallRoot $installRoot -Update | Out-Null
$backup = @(Get-ChildItem -LiteralPath (Join-Path $testRoot 'local\extension-backups') -Directory)
Assert-True ($backup.Count -eq 1) 'Expected one update backup.'
Assert-True ((Get-Content -LiteralPath (Join-Path $backup[0].FullName 'index.html') -Raw) -eq 'old version sentinel') 'Backup did not preserve old files.'
Assert-True ((Get-FileHash -LiteralPath (Join-Path $destination 'index.html')).Hash -eq (Get-FileHash -LiteralPath (Join-Path $package 'extension\index.html')).Hash) 'Updated panel differs.'
Pass 'update preserves previous files and verifies new files'

$foreignRoot = Join-Path $testRoot 'foreign\extensions'
$foreign = Join-Path $foreignRoot "$extensionId\CSXS"
New-Item -ItemType Directory -Path $foreign -Force | Out-Null
[IO.File]::WriteAllText((Join-Path $foreign 'manifest.xml'), '<ExtensionManifest ExtensionBundleId="another.extension"/>')
Expect-Failure { & $installer -InstallRoot $foreignRoot -Update } 'identity does not match'
Pass 'unrelated extension is not overwritten'

# Mock only the network boundary; execute the real online installer and packaged installer.
$fixture = @{ downloadCount = 0; badChecksum = $false; zip = $zip; sum = (Join-Path $project 'dist\SHA256SUMS.txt'); packageName = $packageName }
$fixture.metadata = [pscustomobject]@{
  draft = $false; prerelease = $false; tag_name = "v$version"
  assets = @(
    [pscustomobject]@{name="$packageName.zip";browser_download_url="https://github.com/nongrujiu99/illustrator-translator/releases/download/v$version/$packageName.zip"},
    [pscustomobject]@{name='SHA256SUMS.txt';browser_download_url="https://github.com/nongrujiu99/illustrator-translator/releases/download/v$version/SHA256SUMS.txt"}
  )
}
$global:TranslatorInstallTestFixture = $fixture
function Invoke-RestMethod { param($Uri, $Headers) return $global:TranslatorInstallTestFixture.metadata }
function Invoke-WebRequest {
  param([switch]$UseBasicParsing, $Uri, $OutFile, $Headers)
  $global:TranslatorInstallTestFixture.downloadCount++
  if ($Uri.EndsWith('.zip')) { Copy-Item -LiteralPath $global:TranslatorInstallTestFixture.zip -Destination $OutFile }
  elseif ($global:TranslatorInstallTestFixture.badChecksum) { [IO.File]::WriteAllText($OutFile, (('0' * 64) + "  $($global:TranslatorInstallTestFixture.packageName).zip")) }
  else { Copy-Item -LiteralPath $global:TranslatorInstallTestFixture.sum -Destination $OutFile }
}
$online = Join-Path $project 'install.ps1'
$onlineRoot = Join-Path $testRoot 'online\extensions'
& $online -InstallRoot $onlineRoot -Version "v$version" | Out-Null
Assert-True (Test-Path -LiteralPath (Join-Path $onlineRoot "$extensionId\CSXS\manifest.xml")) 'Online install failed.'
Assert-True ($fixture.downloadCount -eq 2) 'Expected ZIP and checksum downloads.'
Pass 'online installer validates release assets and installs verified package'
& $online -InstallRoot $onlineRoot | Out-Null
Assert-True (@(Get-ChildItem -LiteralPath (Join-Path $testRoot 'online\extension-backups') -Directory).Count -eq 1) 'Online update missing backup.'
Pass 'online installer updates an existing installation with backup'

$fixture.badChecksum = $true
$rejectedRoot = Join-Path $testRoot 'rejected\extensions'
Expect-Failure { & $online -InstallRoot $rejectedRoot } 'SHA-256 verification failed'
Assert-True (-not (Test-Path -LiteralPath $rejectedRoot)) 'Checksum failure still wrote installation.'
Pass 'corrupt package is rejected before installation'
$fixture.badChecksum = $false
$fixture.metadata.assets[0].browser_download_url = 'https://example.invalid/package.zip'
Expect-Failure { & $online -InstallRoot $rejectedRoot } 'Unexpected release asset origin'
Pass 'assets outside the expected repository release are rejected'
Write-Output "$passed installation checks passed. Test files: $testRoot"
Remove-Variable -Name TranslatorInstallTestFixture -Scope Global
