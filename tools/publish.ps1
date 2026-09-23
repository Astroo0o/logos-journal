# Builds the Logos upload zip for Cloudflare Pages, and keeps a timestamped backup
# of what you are about to publish.
#
#   Right-click -> Run with PowerShell,  or:   .\tools\publish.ps1
#
# Then: Cloudflare dashboard -> Workers & Pages -> gcjournal -> Create deployment
#       -> Production -> upload logos.zip -> Save and deploy
#
# Upload the ZIP, never loose files. Selecting index.html and _headers
# individually produces a deployment that reports success and then serves 404.

$ErrorActionPreference = 'Stop'
$root   = Split-Path -Parent $PSScriptRoot
$deploy = Join-Path $root 'deploy'
$zip    = Join-Path $root 'logos.zip'
$backups= Join-Path $root 'backups'

$index = Join-Path $deploy 'index.html'
if (-not (Test-Path $index)) { throw "deploy\index.html is missing - nothing to publish." }

# Refuse to publish a file that is obviously broken or unconfigured.
$html = Get-Content $index -Raw
if ($html -notmatch 'sb_publishable_') {
    throw "deploy\index.html has no publishable key in it. Publishing this would sign you out of the live site. Fix CLOUD first."
}
if ($html -match 'sb_secret_[A-Za-z0-9]{6,}') {
    throw "STOP: deploy\index.html contains a SECRET key. Never publish that - it bypasses row-level security. Remove it first."
}
# The AI features talk to an edge function precisely so that no model-provider
# key ever has to be here. Anyone who opens the site can read page source and
# spend whatever they find in it - including a free allowance.
if ($html -match 'sk-ant-[A-Za-z0-9_\-]{6,}') {
    throw "STOP: deploy\index.html contains an ANTHROPIC key. It belongs in Supabase's secret store - 'npx supabase secrets set ANTHROPIC_API_KEY=...' - and the page should be calling /functions/v1/ai instead. Remove it first."
}
if ($html -match 'gsk_[A-Za-z0-9]{20,}') {
    throw "STOP: deploy\index.html contains a GROQ key. It belongs in Supabase's secret store - 'npx supabase secrets set GROQ_API_KEY=...' - and the page should be calling /functions/v1/ai instead. Remove it first."
}
# There is no safe pattern for a Cloudflare API token - it looks like any other
# 40-character string - so catch the call it would have to appear next to.
if ($html -match 'api\.cloudflare\.com/client/v4/accounts') {
    throw "STOP: deploy\index.html calls the Cloudflare AI API directly, which means a CF_API_TOKEN is in the page or about to be. That call belongs in supabase/functions/ai/index.ts. Remove it first."
}

# Keep the last few versions so a bad edit is always recoverable.
if (-not (Test-Path $backups)) { New-Item -ItemType Directory -Path $backups | Out-Null }
$stamp = Get-Date -Format 'yyyy-MM-dd_HHmm'
Copy-Item $index (Join-Path $backups "index_$stamp.html")
Get-ChildItem $backups -Filter 'index_*.html' |
    Sort-Object LastWriteTime -Descending | Select-Object -Skip 10 | Remove-Item -Force

if (Test-Path $zip) { Remove-Item $zip -Force }
Compress-Archive -Path (Join-Path $deploy '*') -DestinationPath $zip

Add-Type -AssemblyName System.IO.Compression.FileSystem
$a = [System.IO.Compression.ZipFile]::OpenRead($zip)
Write-Host ""
Write-Host "Zip contents (these must be at the root, not inside a folder):" -ForegroundColor Cyan
$a.Entries | ForEach-Object { "   {0}  ({1:N0} bytes)" -f $_.FullName, $_.Length }
$a.Dispose()

Write-Host ""
Write-Host "Backed up to: backups\index_$stamp.html" -ForegroundColor DarkGray
Write-Host "Ready to upload: $zip" -ForegroundColor Green
Write-Host "   -> Cloudflare: Workers and Pages > gcjournal > Create deployment > Production" -ForegroundColor Green
Write-Host ""
