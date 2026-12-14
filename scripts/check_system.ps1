# WalkTwice360 - system check
# Usage: powershell -ExecutionPolicy Bypass -File scripts\check_system.ps1

Write-Host "`n=== Machine ===" -ForegroundColor Cyan
$os  = Get-CimInstance Win32_OperatingSystem
$cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
$ram = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB, 1)
Write-Host ("OS   : {0} ({1})" -f $os.Caption, $os.OSArchitecture)
Write-Host ("CPU  : {0} - {1} cores / {2} threads" -f $cpu.Name.Trim(), $cpu.NumberOfCores, $cpu.NumberOfLogicalProcessors)
Write-Host ("RAM  : {0} GB" -f $ram)

Write-Host "`n=== GPUs ===" -ForegroundColor Cyan
Get-CimInstance Win32_VideoController | ForEach-Object { Write-Host (" - {0}" -f $_.Name) }

$hasNvidia = $false
if (Get-Command nvidia-smi -ErrorAction SilentlyContinue) {
    $hasNvidia = $true
    Write-Host "`nNVIDIA details (name, total memory, driver):"
    nvidia-smi --query-gpu=name,memory.total,driver_version --format=csv,noheader
}

Write-Host "`n=== Disks ===" -ForegroundColor Cyan
Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3" | ForEach-Object {
    Write-Host ("{0} free {1} GB of {2} GB" -f $_.DeviceID, [math]::Round($_.FreeSpace/1GB), [math]::Round($_.Size/1GB))
}

Write-Host "`n=== Tools ===" -ForegroundColor Cyan
function Test-Tool($name, $cmd) {
    if (Get-Command $cmd -ErrorAction SilentlyContinue) { Write-Host ("[ok]      {0}" -f $name) -ForegroundColor Green }
    else { Write-Host ("[missing] {0}" -f $name) -ForegroundColor Yellow }
}
Test-Tool "Python"  "python"
Test-Tool "ffmpeg"  "ffmpeg"
Test-Tool "Git"     "git"
Test-Tool "WSL"     "wsl"
Test-Tool "Docker"  "docker"

Write-Host "`n=== Verdict ===" -ForegroundColor Cyan
if ($hasNvidia) {
    Write-Host "NVIDIA GPU found: check memory above. 8 GB+ runs every phase locally."
} else {
    Write-Host "No NVIDIA GPU detected. Phase 0 (export + SLAM) still works here."
    Write-Host "Run the AI phases (2+) on a free cloud GPU notebook (Colab / Kaggle) until you have one."
}
if ($ram -lt 16) { Write-Host "RAM under 16 GB: export 5.7K instead of 8K and close other apps." }
Write-Host ""
