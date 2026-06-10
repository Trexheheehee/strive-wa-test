# ============================================================
# start-dev.ps1  -  wacrm local dev launcher
# Starts the Next.js dev server AND ngrok tunnel together.
#
# Usage (from project root):
#   .\start-dev.ps1
# ============================================================

$PORT         = 3000
$NGROK_DOMAIN = "lagoon-imply-omnivore.ngrok-free.dev"

# Refresh PATH so winget-installed ngrok is found
$machinePath = [System.Environment]::GetEnvironmentVariable("PATH", "Machine")
$userPath    = [System.Environment]::GetEnvironmentVariable("PATH", "User")
$env:PATH    = "$machinePath;$userPath"

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "   wacrm  -  local dev launcher"         -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

if (-not (Get-Command ngrok -ErrorAction SilentlyContinue)) {
    Write-Host "[ERROR] ngrok not found in PATH." -ForegroundColor Red
    Write-Host "        Install: winget install ngrok.ngrok" -ForegroundColor Yellow
    exit 1
}

# Auto-cleanup: kill any process already using port 3000
$oldPid = (netstat -ano | Select-String ":3000 .*LISTENING" | ForEach-Object { ($_ -split "\s+")[-1] } | Select-Object -First 1)
if ($oldPid) {
    Write-Host "[0/2] Cleaning up old process on port 3000 (PID $oldPid)..." -ForegroundColor Yellow
    taskkill /PID $oldPid /F 2>&1 | Out-Null
    Start-Sleep -Seconds 1
}
# Kill any stale ngrok
taskkill /IM ngrok.exe /F 2>&1 | Out-Null

Write-Host "[1/2] Starting ngrok tunnel..." -ForegroundColor Green
Write-Host "      Domain : https://$NGROK_DOMAIN"                              -ForegroundColor Yellow
Write-Host "      Webhook: https://$NGROK_DOMAIN/api/whatsapp/webhook"         -ForegroundColor Magenta
Write-Host ""

# Build the ngrok arguments as an array to avoid quoting issues
$ngrokArgs = @("http", $PORT, "--domain=$NGROK_DOMAIN", "--log=stdout")

$ngrokProcess = Start-Process -FilePath "ngrok" `
    -ArgumentList $ngrokArgs `
    -PassThru `
    -WindowStyle Hidden

# Give ngrok 4 seconds to connect
Start-Sleep -Seconds 4

Write-Host "[2/2] Starting Next.js dev server on port $PORT..." -ForegroundColor Green
Write-Host ""
Write-Host "  Local  : http://localhost:$PORT"    -ForegroundColor Cyan
Write-Host "  Public : https://$NGROK_DOMAIN"     -ForegroundColor Cyan
Write-Host ""
Write-Host "  Press Ctrl+C to stop everything."   -ForegroundColor Gray
Write-Host ""

try {
    npm run dev
} finally {
    Write-Host ""
    Write-Host "Stopping ngrok..." -ForegroundColor Yellow
    if ($ngrokProcess -and -not $ngrokProcess.HasExited) {
        $ngrokProcess.Kill()
    }
    Write-Host "All stopped. Bye!" -ForegroundColor Green
}
