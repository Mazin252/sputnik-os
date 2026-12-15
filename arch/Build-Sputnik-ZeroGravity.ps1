<#
.SYNOPSIS
  Builds Sputnik OS Zero Gravity 0.6 on Windows 11 with WSL 2. One command, no Linux desktop needed.
.DESCRIPTION
  Uses an existing WSL 2 distribution (Debian by default) only as a host: a separate, checksummed Arch Linux environment is
  unpacked under /var/tmp/sputnik-builds inside it. Your distribution, its packages and your files are not changed or deleted.
.EXAMPLE
  .\Build-Sputnik-ZeroGravity.ps1
.EXAMPLE
  .\Build-Sputnik-ZeroGravity.ps1 -Dev            # test image with SSH; never publish it
.EXAMPLE
  .\Build-Sputnik-ZeroGravity.ps1 -CleanUp        # shows the Sputnik build folders and their size, and asks before removing them
#>
param(
    [string]$Distro = 'Debian',
    [string]$OutDir = (Join-Path $env:USERPROFILE ("Downloads\Sputnik_Zero_Gravity_0.6-" + (Get-Date -Format 'yyyyMMdd-HHmmss'))),
    [switch]$Dev,
    [switch]$CleanUp
)
$ErrorActionPreference = 'Stop'
$env:WSL_UTF8 = '1'
function Step($t) { Write-Host "`n[Sputnik] $t" -ForegroundColor Cyan }
function ToWsl($p) { $f = [IO.Path]::GetFullPath($p); '/mnt/' + $f.Substring(0, 1).ToLower() + ($f.Substring(2) -replace '\\', '/') }
$src = Split-Path $PSScriptRoot -Parent

Step 'Checking this computer'
if (-not (Get-Command wsl.exe -ErrorAction SilentlyContinue)) { throw 'WSL is not installed. Run "wsl --install" first.' }
$list = wsl.exe -l -v | ForEach-Object { $_.Trim('* ').Trim() }
if (-not ($list -match "^$Distro\s+\S+\s+2$")) { throw "WSL 2 distribution '$Distro' was not found. Installed: $((wsl.exe -l -q) -join ', ')" }

if ($CleanUp) {
    wsl.exe -d $Distro -u root -- du -sh /var/tmp/sputnik-builds/arch
    $a = Read-Host 'Remove this Sputnik build environment? It will be downloaded again next time (yes/no)'
    if ($a -eq 'yes') {
        # unmount first: the build environment has bind mounts of /dev and of the Windows drive
        wsl.exe -d $Distro -u root -- sh -c 'R=/var/tmp/sputnik-builds/arch/root.x86_64; umount -R $R 2>/dev/null; if grep -q " $R" /proc/mounts; then echo "Still in use. Run wsl --shutdown and try again."; exit 1; fi; rm -rf --one-file-system /var/tmp/sputnik-builds/arch && echo Removed'
    }
    return
}
function Vhd { Get-ChildItem "$env:LOCALAPPDATA\Packages", "$env:LOCALAPPDATA\wsl" -Recurse -Filter ext4.vhdx -ErrorAction SilentlyContinue | Measure-Object Length -Sum | ForEach-Object { $_.Sum / 1GB } }
$free = (Get-PSDrive ($env:USERPROFILE.Substring(0, 1))).Free / 1GB
$vhd0 = Vhd; $low = $free
Write-Host ("  Free space: {0:N1} GB" -f $free)
if ($free -lt 9) { throw ("{0:N1} GB free. The build needs about 9 GB (6 GB of work files, which are removed again, and 2 GB for the result)." -f $free) }
if (Get-Process vmware-vmx -ErrorAction SilentlyContinue) { Write-Warning 'A virtual machine is running. The build will be slower.' }
$old = Get-ChildItem (Join-Path $env:USERPROFILE 'Downloads') -Filter 'Sputnik*' -Directory -ErrorAction SilentlyContinue
if ($old) { Write-Host "  Earlier builds are kept: $($old.Count) folders in Downloads" }

Step "Building in WSL ($Distro). The first run downloads about 1.5 GB."
New-Item -ItemType Directory -Force $OutDir | Out-Null
$t = [Diagnostics.Stopwatch]::StartNew()
$extra = @(); if ($Dev) { $extra += '--dev' }
# watch the free space of the Windows drive while the build runs: lowest value = real peak cost, WSL disk growth included
$watch = Start-Job { param($d, $f) $m = [double]::MaxValue; while ($true) { $x = (Get-PSDrive $d).Free; if ($x -lt $m) { $m = $x; Set-Content $f $m }; Start-Sleep 3 } } -ArgumentList $env:USERPROFILE.Substring(0, 1), (Join-Path $env:TEMP 'sputnik-low.txt')
$ErrorActionPreference = 'Continue'      # a Linux warning on stderr is not a failure; the exit code decides
wsl.exe -d $Distro -u root -- bash "$(ToWsl (Join-Path $PSScriptRoot 'build\wsl-entry.sh'))" (ToWsl $src) (ToWsl $OutDir) @extra
$code = $LASTEXITCODE; $ErrorActionPreference = 'Stop'; Stop-Job $watch; Remove-Job $watch -Force; $global:LASTEXITCODE = $code
$lowFile = Join-Path $env:TEMP 'sputnik-low.txt'
if (Test-Path $lowFile) { $low = [double](Get-Content $lowFile) / 1GB; Remove-Item $lowFile }
Add-Content -Encoding utf8 (Join-Path $OutDir 'STORAGE_REPORT.txt') ("Windows drive: {0:N1} GB free before, {1:N1} GB at the lowest point (peak cost {2:N1} GB)`nWSL disk: {3:N1} GB before, {4:N1} GB after" -f $free, $low, ($free - $low), $vhd0, (Vhd))
if ($LASTEXITCODE -ne 0) { throw "The build stopped (code $LASTEXITCODE). See $OutDir\BUILD_LOG.txt" }

Step 'Checking the result'
$iso = Get-ChildItem $OutDir -Filter *.iso | Select-Object -First 1
$want = ((Get-Content (Join-Path $OutDir 'SHA256SUMS')) -split '\s+')[0]
$got = (Get-FileHash $iso.FullName -Algorithm SHA256).Hash
if ($got -ne $want) { throw 'The checksum on Windows does not match. Do not use this ISO.' }
Write-Host ("`n  {0}`n  {1:N2} GB, SHA-256 verified, {2:N0} minutes`n" -f $iso.FullName, ($iso.Length / 1GB), $t.Elapsed.TotalMinutes) -ForegroundColor Green
