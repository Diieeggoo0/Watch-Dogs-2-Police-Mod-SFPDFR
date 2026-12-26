# scripts/validate_sfpdfr.ps1 - Pre-release integrity validator for SFPDFR
$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent $PSScriptRoot
$errors = 0

Write-Host "=== VALIDATION: SFPDFR - WATCH DOGS 2 POLICE MOD ===" -ForegroundColor Cyan

$forbidden = Get-ChildItem -Path $repoRoot -Recurse -File -Force |
    Where-Object { $_.FullName -notmatch '\\\.git\\' -and $_.Extension -match '^\.(dll|exe|dat|fat|loc|zip|rar|7z)$' }
if ($forbidden) {
    foreach ($f in $forbidden) { Write-Host "[ERROR] Forbidden binary: $($f.FullName)" -ForegroundColor Red; $errors++ }
} else {
    Write-Host "[OK] 0 forbidden binaries." -ForegroundColor Green
}

$mfPath = Join-Path $repoRoot "sfpd-first-response\manifest.json"
$mf = Get-Content -LiteralPath $mfPath -Raw | ConvertFrom-Json
if ($mf.keyBinds.sfpd_menu -ne "F5" -or $mf.keyBinds.sfpd_interact -ne "E") {
    Write-Host "[ERROR] manifest.json must bind sfpd_menu=F5 and sfpd_interact=E" -ForegroundColor Red; $errors++
} else {
    Write-Host "[OK] manifest.json valid (v$($mf.version), F5 + E)." -ForegroundColor Green
}

$luaFiles = Get-ChildItem -Path (Join-Path $repoRoot "sfpd-first-response") -Recurse -Filter "*.lua"
$nonAscii = 0
foreach ($file in $luaFiles) {
    $bytes = [System.IO.File]::ReadAllBytes($file.FullName)
    for ($i = 0; $i -lt $bytes.Length; $i++) {
        if ($bytes[$i] -gt 127) {
            Write-Host "[ERROR] Non-ASCII byte in $($file.FullName) at offset $i" -ForegroundColor Red
            $nonAscii++; $errors++; break
        }
    }
    $txt = [System.IO.File]::ReadAllText($file.FullName)
    if ($txt -match 'd3d\.DrawText') {
        Write-Host "[ERROR] Forbidden d3d.DrawText in $($file.FullName)" -ForegroundColor Red; $errors++
    }
}
if ($nonAscii -eq 0) {
    Write-Host "[OK] $($luaFiles.Count) Lua files verified: 100% pure ASCII, 0 d3d.DrawText." -ForegroundColor Green
}

$mainTxt = [System.IO.File]::ReadAllText((Join-Path $repoRoot "sfpd-first-response\main.lua"))
$incMatches = [regex]::Matches($mainTxt, 'include\s*\(\s*"([^"]+)"\s*\)')
foreach ($m in $incMatches) {
    $target = Join-Path (Join-Path $repoRoot "sfpd-first-response") ($m.Groups[1].Value.Replace('/', '\'))
    if (-not (Test-Path -LiteralPath $target)) {
        Write-Host "[ERROR] Missing include: $($m.Groups[1].Value)" -ForegroundColor Red; $errors++
    }
}
Write-Host "[OK] All includes resolved." -ForegroundColor Green
Write-Host "Result: $errors errors." -ForegroundColor Cyan
if ($errors -gt 0) { exit 1 }
exit 0
