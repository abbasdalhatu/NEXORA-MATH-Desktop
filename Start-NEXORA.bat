
@echo off
setlocal EnableExtensions
title NEXORA-MATH Launcher

cd /d "%~dp0"

set "ROOT=%~dp0"
set "SERVER=%ROOT%llama-server.exe"
set "MODEL=%ROOT%models\nexora-math-1.4.gguf"
set "PROMPT=%ROOT%system.txt"
set "CONFIG=%ROOT%ui-config.json"
set "PORT=8080"
set "URL=http://127.0.0.1:%PORT%/"

echo.
echo ==========================================
echo              NEXORA-MATH
echo           Offline AI Assistant
echo ==========================================
echo.

REM 1. CHECK REQUIRED FILES

if not exist "%SERVER%" (
    echo ERROR: llama-server.exe not found.
    goto ERROR_EXIT
)

if not exist "%MODEL%" (
    echo ERROR: NEXORA model not found.
    goto ERROR_EXIT
)

if not exist "%PROMPT%" (
    echo ERROR: System prompt not found.
    goto ERROR_EXIT
)

if not exist "%CONFIG%" (
    echo ERROR: UI configuration not found.
    goto ERROR_EXIT
)

REM 2. VERIFY UI CONFIGURATION

echo Checking NEXORA configuration...

powershell -NoProfile -Command ^
 "$ErrorActionPreference='Stop';" ^
 "$c=Get-Content -LiteralPath '%CONFIG%' -Raw -Encoding UTF8 | ConvertFrom-Json;" ^
 "if ($c.systemMessage -isnot [string]) { throw 'systemMessage must be a string.' };" ^
 "$p=[System.IO.File]::ReadAllText('%PROMPT%', [System.Text.Encoding]::UTF8);" ^
 "if ($c.systemMessage -cne $p) { throw 'UI prompt does not match system.txt.' };" ^
 "Write-Host 'Configuration verified.';"

if errorlevel 1 (
    echo ERROR: Configuration validation failed.
    goto ERROR_EXIT
)

REM 3. CHECK WHETHER NEXORA IS ALREADY RUNNING

echo Checking port %PORT%...

powershell -NoProfile -Command ^
 "$c=Get-NetTCPConnection -LocalPort %PORT% -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1;" ^
 "if (-not $c) { exit 0 };" ^
 "$p=Get-CimInstance Win32_Process -Filter ('ProcessId=' + $c.OwningProcess);" ^
 "if ($p.ExecutablePath -ieq '%SERVER%' -and $p.CommandLine -like '*nexora-math-1.4.gguf*') {" ^
 " try { Invoke-RestMethod -Uri 'http://127.0.0.1:%PORT%/health' -TimeoutSec 3 | Out-Null; exit 2 } catch { exit 1 }" ^
 "} else { exit 1 }"

if errorlevel 2 goto SERVER_READY
if errorlevel 1 goto PORT_CONFLICT

echo Port is available.

REM 4. START NEXORA ENGINE

echo.
echo Starting NEXORA-MATH engine...
echo.

start "NEXORA-MATH Engine" /min cmd /c ""%SERVER%" --model "%MODEL%" --ctx-size 12288 --n-gpu-layers 0 --reasoning off --parallel 1 --ui-config-file "%CONFIG%" --host 127.0.0.1 --port %PORT%"

REM 5. WAIT FOR SERVER

echo Waiting for NEXORA engine...

set /a ATTEMPTS=0
set /a MAX_ATTEMPTS=90

:WAIT_SERVER

timeout /t 2 /nobreak >nul
set /a ATTEMPTS+=1

powershell -NoProfile -Command ^
 "try { Invoke-RestMethod -Uri 'http://127.0.0.1:%PORT%/health' -TimeoutSec 2 | Out-Null; exit 0 } catch { exit 1 }"

if not errorlevel 1 goto SERVER_READY
if %ATTEMPTS% GEQ %MAX_ATTEMPTS% goto SERVER_TIMEOUT

goto WAIT_SERVER

REM 6. SERVER READY

:SERVER_READY

echo.
echo ==========================================
echo          NEXORA-MATH IS READY
echo ==========================================
echo.
echo Engine: Running
echo Model: nexora-math-1.4
echo Context: 12288
echo GPU layers: 0
echo Reasoning: Off
echo Interface: %URL%
echo.

start "" "%URL%"

echo NEXORA-MATH is running.
echo Use Stop-NEXORA.bat to shut it down.
echo.

endlocal
exit /b 0

REM 7. PORT CONFLICT

:PORT_CONFLICT

echo.
echo ERROR: Port %PORT% is occupied.
echo The existing process is not a verified NEXORA server,
echo or the existing NEXORA server is not healthy.
echo.
goto ERROR_EXIT

REM 8. STARTUP TIMEOUT

:SERVER_TIMEOUT

echo.
echo ERROR: NEXORA failed to become ready.
echo Check whether the model loaded successfully.
echo Check the engine window for error messages.
goto ERROR_EXIT

REM 9. ERROR HANDLER

:ERROR_EXIT

echo.
echo NEXORA-MATH could not be started.
echo.
pause

endlocal
exit /b 1
