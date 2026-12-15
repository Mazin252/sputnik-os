<#
.SYNOPSIS
  Writes Sputnik OS to a USB flash drive, so that a computer can start from it.
.DESCRIPTION
  Shows only USB drives. The internal disk, the Windows disk and anything larger than 256 GB can never be chosen.
  EVERYTHING ON THE FLASH DRIVE IS ERASED. You have to type the number of the drive and the word ERASE before anything happens.
  Run it in Windows Terminal as administrator (right-click, Run as administrator).
.EXAMPLE
  .\Write-Sputnik-USB.ps1                              # newest Sputnik ISO in Downloads
.EXAMPLE
  .\Write-Sputnik-USB.ps1 -Iso C:\path\to\file.iso
#>
param([string]$Iso)
$ErrorActionPreference = 'Stop'
function Stop-Here($t) { Write-Host "`n$t`n" -ForegroundColor Yellow; exit 1 }
$me = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
if (-not $me.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { Stop-Here 'Please run this in a terminal opened with "Run as administrator".' }
if (-not $Iso) {
    $Iso = Get-ChildItem (Join-Path $env:USERPROFILE 'Downloads') -Recurse -Depth 1 -Filter 'Sputnik_Zero_Gravity*_amd64.iso' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1 -ExpandProperty FullName
}
if (-not $Iso -or -not (Test-Path -LiteralPath $Iso)) { Stop-Here 'No Sputnik ISO was found. Use -Iso to name it.' }
$file = Get-Item -LiteralPath $Iso
Write-Host "`nImage: $($file.FullName)  ($([math]::Round($file.Length/1GB, 2)) GB)"
$sums = Join-Path $file.DirectoryName 'SHA256SUMS'
$want = $null
if (Test-Path -LiteralPath $sums) { $want = ((Get-Content -LiteralPath $sums | Where-Object { $_ -match [regex]::Escape($file.Name) }) -split '\s+')[0] }
Write-Host 'Checking the image...'
$hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
if ($want -and $hash -ne $want) { Stop-Here 'The image is damaged (its checksum is wrong). Nothing was written.' }

$drives = @(Get-Disk | Where-Object { $_.BusType -eq 'USB' -and -not $_.IsBoot -and -not $_.IsSystem -and $_.Size -gt $file.Length -and $_.Size -lt 275GB })
if (-not $drives) { Stop-Here 'No suitable USB flash drive is plugged in (4 GB or more). Plug it in and run this again.' }
Write-Host "`nUSB drives:"
foreach ($d in $drives) {
    $v = (Get-Partition -DiskNumber $d.Number -ErrorAction SilentlyContinue | Get-Volume -ErrorAction SilentlyContinue | ForEach-Object { "$($_.DriveLetter): '$($_.FileSystemLabel)' $([math]::Round(($_.Size-$_.SizeRemaining)/1GB,1)) GB used" }) -join ', '
    Write-Host ("  [{0}]  {1}  {2:N1} GB   {3}" -f $d.Number, $d.FriendlyName, ($d.Size / 1GB), $v)
}
$n = Read-Host "`nNumber of the drive to ERASE and turn into Sputnik (Enter = cancel)"
$disk = $drives | Where-Object { "$($_.Number)" -eq $n }
if (-not $disk) { Stop-Here 'Cancelled. Nothing was changed.' }
Write-Host ("`nEverything on {0} ({1:N1} GB) will be erased. This cannot be undone." -f $disk.FriendlyName, ($disk.Size / 1GB)) -ForegroundColor Red
if ((Read-Host 'Type ERASE to continue') -cne 'ERASE') { Stop-Here 'Cancelled. Nothing was changed.' }
# the same drive must still be there
$again = Get-Disk -Number $disk.Number
if ($again.UniqueId -ne $disk.UniqueId -or $again.BusType -ne 'USB' -or $again.IsBoot -or $again.IsSystem) { Stop-Here 'The drive changed. Nothing was written.' }

Write-Host 'Preparing the drive...'
if ($again.PartitionStyle -ne 'RAW') { Clear-Disk -Number $disk.Number -RemoveData -RemoveOEM -Confirm:$false }
Start-Sleep 2
$src = [IO.File]::OpenRead($file.FullName)
# .NET refuses to open a drive by name, so it is opened through Windows itself (no buffering: the check below reads the real drive)
Add-Type -Namespace Sputnik -Name Native -MemberDefinition @"
[DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
public static extern Microsoft.Win32.SafeHandles.SafeFileHandle CreateFile(string name, uint access, uint share, IntPtr sec, uint mode, uint flags, IntPtr template);
"@
$handle = [Sputnik.Native]::CreateFile("\\.\PhysicalDrive$($disk.Number)", [uint32]3221225472, 3, [IntPtr]::Zero, 3, [uint32]2147483648, [IntPtr]::Zero)
if ($handle.IsInvalid) { $src.Dispose(); Stop-Here "Windows did not allow writing to the drive (error $([Runtime.InteropServices.Marshal]::GetLastWin32Error())). Close Explorer windows that show it and try again." }
$dst = New-Object IO.FileStream($handle, [IO.FileAccess]::ReadWrite, 4096, $false)
try {
    $buf = New-Object byte[] (4MB); $done = 0L
    while (($r = $src.Read($buf, 0, $buf.Length)) -gt 0) {
        $w = [int]([math]::Ceiling($r / 512) * 512); if ($w -ne $r) { [Array]::Clear($buf, $r, $w - $r) }
        $dst.Write($buf, 0, $w); $done += $r
        Write-Progress -Activity 'Writing Sputnik OS' -Status ("{0:N2} of {1:N2} GB" -f ($done / 1GB), ($file.Length / 1GB)) -PercentComplete ($done * 100 / $file.Length)
    }
    $dst.Flush($true)
    Write-Host 'Checking what was written...'
    [void]$dst.Seek(0, 'Begin'); $sha = [Security.Cryptography.SHA256]::Create(); $left = $file.Length
    while ($left -gt 0) {
        $r = $dst.Read($buf, 0, $buf.Length); if ($r -le 0) { throw 'The drive could not be read back.' }
        $use = [int][math]::Min($r, $left); [void]$sha.TransformBlock($buf, 0, $use, $null, 0); $left -= $use
        Write-Progress -Activity 'Checking' -PercentComplete (($file.Length - $left) * 100 / $file.Length)
    }
    [void]$sha.TransformFinalBlock($buf, 0, 0)
    $got = -join ($sha.Hash | ForEach-Object { $_.ToString('X2') })
} finally { $src.Dispose(); $dst.Dispose(); Write-Progress -Activity 'Checking' -Completed }
Update-HostStorageCache -ErrorAction SilentlyContinue
if ($got -ne $hash) { Stop-Here 'The flash drive did not keep the data correctly. Try again or use another drive.' }
Write-Host "`nDone: the flash drive is ready and verified." -ForegroundColor Green
Write-Host @'

Start from it:
  1. Leave the drive plugged in and restart the computer.
  2. Lenovo ThinkPad: press F12 when the logo appears and choose the USB drive. (Other makes: F12, F9, F11 or Esc.)
  3. Choose "Sputnik OS". If the screen stays black, restart and choose "Safe graphics".

Windows may offer to format the drive when you plug it in later. Say no: it only means Windows cannot read Linux.
'@
