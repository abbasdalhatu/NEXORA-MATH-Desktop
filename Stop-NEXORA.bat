
@echo off
setlocal EnableExtensions
title Stop NEXORA-MATH

set "NEXORA_ROOT=%~dp0"

echo.
echo ==========================================
echo          STOPPING NEXORA-MATH
echo ==========================================
echo.

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
 "$root = [IO.Path]::GetFullPath($env:NEXORA_ROOT);" ^
 "$model = [IO.Path]::GetFullPath((Join-Path $root 'models\nexora-math-1.4.gguf'));" ^
 "$targets = @(Get-CimInstance Win32_Process | Where-Object { $_.Name -eq 'llama-server.exe' -and $_.CommandLine -and $_.CommandLine.Contains($model) -and $_.CommandLine.Contains('--port 8080') });" ^
 "if ($targets.Count -eq 0) { Write-Host 'NEXORA-MATH is not currently running.'; exit 0 };" ^
 "foreach ($p in $targets) { Write-Host ('Stopping NEXORA-MATH PID ' + $p.ProcessId + '...'); Stop-Process -Id $p.ProcessId -Force -ErrorAction Stop };" ^
 "Start-Sleep -Seconds 2;" ^
 "$remaining = @(Get-CimInstance Win32_Process | Where-Object { $_.Name -eq 'llama-server.exe' -and $_.CommandLine -and $_.CommandLine.Contains($model) -and $_.CommandLine.Contains('--port 8080') });" ^
 "if ($remaining.Count -gt 0) { throw 'NEXORA-MATH process is still running.' };" ^
 "Write-Host 'NEXORA-MATH server stopped successfully.'"

if errorlevel 1 (
    echo.
    echo ERROR: Could not stop NEXORA-MATH.
    pause
    exit /b 1
)

echo.
echo NEXORA-MATH shutdown complete.
echo.
pause

endlocal
