<#
.SYNOPSIS
    Publica un Embed premium Syntex Labs de la version actual de SFPDFR Police Mod en Discord.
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
$repoUrl = "https://github.com/$repo"
$releaseUrl = "$repoUrl/releases/tag/$tag"
$asset = "SFPDFR_Watch_Dogs_2_Police_Mod_$tag.zip"
$downloadUrl = "$repoUrl/releases/download/$tag/$asset"
$avatar = "https://avatars.githubusercontent.com/Diieeggoo0"
$banner = "https://opengraph.githubassets.com/$tag/$repo"

$changelog = Get-Content -LiteralPath (Join-Path $root "CHANGELOG.md") -Raw -Encoding UTF8
$pattern = "(?s)## \[$([regex]::Escape($ver))\][^\r\n]*\r?\n(.*?)(?=\r?\n## \[|\z)"
$m = [regex]::Match($changelog, $pattern)
$notes = if ($m.Success) { $m.Groups[1].Value.Trim() } else { "New SFPDFR Police Mod release available on GitHub!" }
$notes = [regex]::Replace($notes, '(?m)^###\s+([^\r\n]+)', '### ✨ $1')
$notes = [regex]::Replace($notes, '(?m)^  -\s+', '  ▸ ')
$notes = [regex]::Replace($notes, '(?m)^-\s+', '• ')
if ($notes.Length -gt 3200) { $notes = $notes.Substring(0, 3197) + "..." }

$payload = @{
    username = "SYNTEX LABS • Releases"
    avatar_url = $avatar
    embeds = @(
        @{
            author = @{
                name = "SYNTEX LABS · SFPDFR POLICE MOD (ESP / EN)"
                url = $repoUrl
                icon_url = $avatar
            }
            title = "🚔 SFPDFR Police Mod $tag — New Release / Nueva Versión"
            url = $releaseUrl
            description = "$notes`n`n▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬"
            color = 3899894
            thumbnail = @{ url = $avatar }
            image = @{ url = $banner }
            fields = @(
                @{ name = "🏷️ Version / Versión"; value = "``$tag``"; inline = $true }
                @{ name = "🚔 Mode / Modo"; value = "Standalone · Offline ``-eac_launcher``"; inline = $true }
                @{ name = "🛡️ Status"; value = "Verified · 0 Binaries"; inline = $true }
                @{ name = "🎮 Keybinds / Controles"; value = "``[F5]`` Menú SFPD  •  ``[E]`` Comisaría  •  ``[Y]`` Acudir Dispatch  •  ``[N]`` Rechazar  •  ``[G]`` Alto / Rendirse / Esposar  •  ``[K]`` Código 3"; inline = $false }
                @{ name = "📦 Direct Download / Descarga"; value = "⬇️ [**Download $asset**]($downloadUrl)"; inline = $false }
                @{ name = "🔗 Official Links / Enlaces"; value = "🏠 [GitHub Repository]($repoUrl)  •  📋 [Release $tag]($releaseUrl)  •  📖 [README & Guide]($repoUrl#readme)"; inline = $false }
                @{ name = "⚡ 1-Click Update / Actualizar"; value = "Run ``Install_SFPDFR.bat`` or open **Watch Dogs 2 Launcher Pro** → Option ``[6]``. In-game: ``F1`` → ``reloadall``."; inline = $false }
            )
            footer = @{
                text = "Syntex Labs • SFPDFR Watch Dogs 2 Police Mod (LSPDFR) • MIT License"
                icon_url = $avatar
            }
            timestamp = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
        }
    )
} | ConvertTo-Json -Depth 6

Invoke-RestMethod -Uri $WebhookUrl.Trim() -Method Post -ContentType "application/json; charset=utf-8" -Body ([System.Text.Encoding]::UTF8.GetBytes($payload)) | Out-Null
Write-Host "[OK] Embed premium de SFPDFR Police Mod $tag enviado a MOD-POLICIA-WD2." -ForegroundColor Green
