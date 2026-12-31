<#
.SYNOPSIS
    Publica el anuncio de la version actual de SFPDFR Police Mod en Discord (MOD POLICIA ESP/EN).
.EXAMPLE
    .\scripts\notify_discord.ps1 -WebhookUrl "https://discord.com/api/webhooks/YOUR_ID/YOUR_TOKEN"
#>
param(
    [Parameter(Mandatory = $false)]
    [string]$WebhookUrl = $env:DISCORD_WEBHOOK_SFPDFR,
    [string]$Version = ""
)

$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($WebhookUrl)) {
    Write-Host "[ERROR] Pasa -WebhookUrl o define la variable de entorno DISCORD_WEBHOOK_SFPDFR." -ForegroundColor Red
    exit 1
}

$root = Split-Path -Parent $PSScriptRoot
$manifest = Get-Content -LiteralPath (Join-Path $root "sfpd-first-response\manifest.json") -Raw -Encoding UTF8 | ConvertFrom-Json
$ver = if ($Version) { $Version.TrimStart("v") } else { $manifest.version }
$tag = "v$ver"
$repo = "Diieeggoo0/Watch-Dogs-2-Police-Mod-SFPDFR"
$asset = "SFPDFR_Watch_Dogs_2_Police_Mod_$tag.zip"

$changelog = Get-Content -LiteralPath (Join-Path $root "CHANGELOG.md") -Raw -Encoding UTF8
$pattern = "(?s)## \[$([regex]::Escape($ver))\][^\r\n]*\r?\n(.*?)(?=\r?\n## \[|\z)"
$m = [regex]::Match($changelog, $pattern)
$notes = if ($m.Success) { $m.Groups[1].Value.Trim() } else { "New SFPDFR Police Mod release available on GitHub!" }
if ($notes.Length -gt 1600) { $notes = $notes.Substring(0, 1597) + "..." }

$payload = @{
    username = "Syntex Labs Releases"
    embeds = @(
        @{
            title = "SFPDFR Police Mod $tag — New Release / Nueva Version"
            url = "https://github.com/$repo/releases/tag/$tag"
            description = $notes
            color = 3899894
            fields = @(
                @{ name = "Version"; value = "``$tag``"; inline = $true }
                @{ name = "Controls / Controles"; value = "``[F5]`` Menu | ``[E]`` Station | ``[Y]`` Dispatch | ``[G]`` Stop/Surrender"; inline = $true }
                @{ name = "Direct Download / Descarga (ZIP)"; value = "[Download $asset](https://github.com/$repo/releases/download/$tag/$asset)"; inline = $false }
                @{ name = "Update / Actualizar"; value = "Run ``Install_SFPDFR.bat`` or use **Watch Dogs 2 Launcher Pro** -> Option ``[6]``."; inline = $false }
            )
            footer = @{ text = "Syntex Labs | MOD POLICIA ESP/EN (Channel 1588180804377509928)" }
        }
    )
} | ConvertTo-Json -Depth 6

Invoke-RestMethod -Uri $WebhookUrl.Trim() -Method Post -ContentType "application/json; charset=utf-8" -Body ([System.Text.Encoding]::UTF8.GetBytes($payload)) | Out-Null
Write-Host "[OK] Anuncio de SFPDFR Police Mod $tag enviado al canal MOD POLICIA ESP/EN (1588180804377509928)." -ForegroundColor Green
