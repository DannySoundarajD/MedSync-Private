# Refresh the Catalyst token and write it to the Flutter .env file.
# Usage: .\refresh_catalyst_token.ps1

$projectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$envFile = Join-Path $projectRoot '..\.env' | Resolve-Path
$tokenCommand = 'catalyst token:generate --current'

try {
    $tokenOutput = & catalyst token:generate --current 2>&1
} catch {
    Write-Error "Failed to run catalyst CLI: $_"
    exit 1
}

if ($tokenOutput -match 'Token generated successfully\s*:\s*(\S+)') {
    $token = $matches[1]
    Write-Host "Found Catalyst token: $token"
    $envText = Get-Content $envFile -Raw
    if ($envText -match 'CATALYST_API_TOKEN=.*') {
        $envText = $envText -replace 'CATALYST_API_TOKEN=.*', "CATALYST_API_TOKEN=$token"
    } else {
        $envText += "`nCATALYST_API_TOKEN=$token`n"
    }
    Set-Content -Path $envFile -Value $envText -NoNewline
    Write-Host "Updated .env with the refreshed Catalyst token."
} else {
    Write-Error "Could not extract a Catalyst token from CLI output. Output was: $tokenOutput"
    exit 1
}
