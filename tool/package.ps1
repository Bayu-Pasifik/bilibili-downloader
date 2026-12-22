# Membuat zip portable, installer, dan installer update di build\dist.
#   powershell -File tool\package.ps1            (menyertakan yt-dlp dan ffmpeg)
#   powershell -File tool\package.ps1 -NoTools   (tanpa keduanya)
param([switch]$NoTools)

$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root

$version = (Select-String -Path pubspec.yaml -Pattern '^version:\s*([0-9.]+)').Matches[0].Groups[1].Value

flutter build windows --release
if ($LASTEXITCODE -ne 0) { throw 'flutter build gagal' }

$dist = Join-Path $root 'build\dist'
$stage = Join-Path $root 'build\package\Bilibili Downloader'
foreach ($dir in $dist, $stage) {
    if (Test-Path $dir) { Remove-Item $dir -Recurse -Force }
    New-Item -ItemType Directory -Force $dir | Out-Null
}
Copy-Item 'build\windows\x64\runner\Release\*' $stage -Recurse

# Runtime Visual C++ agar jalan di PC yang belum memasangnya.
foreach ($dll in 'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll') {
    Copy-Item (Join-Path $env:SystemRoot "System32\$dll") $stage
}

$iscc = @(
    (Get-Command iscc.exe -ErrorAction SilentlyContinue).Source
    "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe"
    "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe"
) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if (-not $iscc) { throw 'Inno Setup 6 tidak ditemukan: winget install JRSoftware.InnoSetup' }

function Build-Installer($kind) {
    & $iscc /Qp "/DAppVersion=$version" "/DKind=$kind" "/DSourceDir=$stage" "/DOutputDir=$dist" 'installer\bilibili_downloader.iss'
    if ($LASTEXITCODE -ne 0) { throw 'ISCC gagal' }
}

# Dibuat sebelum bin\ disalin: hanya file ini yang diunggah ke GitHub Releases.
Build-Installer 'update'

if (-not $NoTools) {
    $bin = New-Item -ItemType Directory -Force (Join-Path $stage 'bin')
    foreach ($tool in 'yt-dlp', 'ffmpeg', 'ffprobe') {
        $command = Get-Command "$tool.exe" -ErrorAction SilentlyContinue
        if (-not $command) { throw "$tool tidak ditemukan di PATH (atau pakai -NoTools)" }
        Copy-Item $command.Source $bin
    }
}

$zip = Join-Path $dist "BilibiliDownloader-$version-portable.zip"
Compress-Archive -Path $stage -DestinationPath $zip

Build-Installer 'setup'

Get-ChildItem $dist | Select-Object Name, @{ n = 'MB'; e = { [math]::Round($_.Length / 1MB, 1) } }
