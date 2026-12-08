# Install the addon from the dev machine into WoW on this Windows PC.
# Run it on Windows (for example in VS Code: "Terminal: Create New Integrated Terminal (Local)").
#
#   powershell -ExecutionPolicy Bypass -File install-local.ps1
#
# What it does:
#   1. Builds the zip on the dev machine (ssh: tools/package.sh).
#   2. Copies the zip here (scp).
#   3. Replaces Interface\AddOns\ClickCastCribSheet with it.
# Then type /reload in the game (restart the game if the .toc changed).
#
# The AddOns folder: found by itself if the addon is already installed under the usual WoW folder.
# Otherwise pass -AddOns "D:\Games\World of Warcraft\_xxx_\Interface\AddOns" or set $env:CCC_ADDONS.
param(
    [string]$SshHost = "CromulentPrime",                          # the host name VS Code Remote-SSH uses
    [string]$RemoteDir = "/home/jfjones/DEVELOPMENT/ClickCastCribSheet",
    [string]$AddOns = $env:CCC_ADDONS
)
$ErrorActionPreference = "Stop"
$Name = "ClickCastCribSheet"

# Find the AddOns folder: the one under a WoW game folder that already has this addon.
if (-not $AddOns) {
    $roots = @("C:\Program Files (x86)\World of Warcraft", "C:\Program Files\World of Warcraft", "D:\World of Warcraft")
    $found = foreach ($r in $roots) {
        if (Test-Path $r) {
            Get-ChildItem -Path $r -Directory -Filter "_*_" | ForEach-Object {
                $a = Join-Path $_.FullName "Interface\AddOns"
                if (Test-Path (Join-Path $a $Name)) { $a }
            }
        }
    }
    $found = @($found)
    if ($found.Count -ne 1) {
        Write-Host "Cannot pick the AddOns folder (found $($found.Count))." -ForegroundColor Red
        $found | ForEach-Object { Write-Host "  $_" }
        Write-Host 'Run again with -AddOns "<path to Interface\AddOns>", or set $env:CCC_ADDONS.'
        exit 1
    }
    $AddOns = $found[0]
}
if (-not (Test-Path $AddOns)) { Write-Host "No such folder: $AddOns" -ForegroundColor Red; exit 1 }

Write-Host "Building on $SshHost ..."
$zip = ssh $SshHost "cd '$RemoteDir' && tools/package.sh" | Select-Object -Last 1  # last line = the zip path
if ($zip) { $zip = $zip.Trim() }
if ($LASTEXITCODE -ne 0 -or -not $zip) { Write-Host "Build failed." -ForegroundColor Red; exit 1 }

$tmp = Join-Path $env:TEMP "$Name-install"
if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
New-Item -ItemType Directory $tmp | Out-Null
$local = Join-Path $tmp "addon.zip"
Write-Host "Copying $zip ..."
scp "${SshHost}:$zip" $local
if ($LASTEXITCODE -ne 0) { Write-Host "Copy failed." -ForegroundColor Red; exit 1 }

Expand-Archive -Path $local -DestinationPath $tmp -Force
$new = Join-Path $tmp $Name
if (-not (Test-Path (Join-Path $new "$Name.toc"))) { Write-Host "The zip has no $Name.toc." -ForegroundColor Red; exit 1 }

# Replace the whole folder, so files removed from the addon do not stay behind.
$dest = Join-Path $AddOns $Name
if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
Move-Item $new $dest
Remove-Item $tmp -Recurse -Force

$ver = (Select-String -Path (Join-Path $dest "$Name.toc") -Pattern '^## Version:\s*(.+)$').Matches[0].Groups[1].Value
Write-Host "Installed $Name $ver to $dest" -ForegroundColor Green
Write-Host "In the game: /reload (restart the game if the .toc changed)."
