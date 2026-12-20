

@echo off
setlocal EnableExtensions
title NEXORA-MATH 1.4 Setup

cd /d "%~dp0"

set "ROOT=%~dp0"
set "LOG_DIR=%ROOT%logs"
set "LOG_FILE=%LOG_DIR%\setup.log"
set "FAILED=0"
set "PORT_STATUS=UNKNOWN"
set "MODEL_PATH="
set "PROJECTOR_PATH="

if not exist "%LOG_DIR%" mkdir "%LOG_DIR%" >nul 2>&1
if exist "%LOG_FILE%" del "%LOG_FILE%" >nul 2>&1

echo ==================================================
echo             NEXORA-MATH 1.4
echo             SYSTEM CHECKS
echo ==================================================

call :log ==================================================
call :log NEXORA-MATH 1.4 SETUP REPORT
call :log ==================================================

REM ==================================================
REM [1/8] WINDOWS ARCHITECTURE
REM ==================================================

echo.
call :log [1/8] Checking Windows architecture...

if /i "%PROCESSOR_ARCHITECTURE%"=="AMD64" goto ARCH_OK
if /i "%PROCESSOR_ARCHITEW6432%"=="AMD64" goto ARCH_OK

call :log [ERROR] 64-bit x64 Windows is required.
set "FAILED=1"
goto CHECK_LLAMA

:ARCH_OK
call :log [OK] 64-bit x64 Windows detected.

REM ==================================================
REM [2/8] LLAMA.CPP
REM ==================================================

:CHECK_LLAMA

echo.
call :log [2/8] Checking llama.cpp...

if exist "%ROOT%llama-server.exe" (
    call :log [OK] llama-server.exe
) else (
    call :log [ERROR] llama-server.exe missing.
    set "FAILED=1"
)

REM ==================================================
REM [3/8] MODEL FILES
REM ==================================================

echo.
call :log [3/8] Checking NEXORA model files...

if exist "%ROOT%models\nexora-math-1.4.gguf" (
    set "MODEL_PATH=%ROOT%models\nexora-math-1.4.gguf"
) else if exist "%ROOT%nexora-math-1.4.gguf" (
    set "MODEL_PATH=%ROOT%nexora-math-1.4.gguf"
)

if defined MODEL_PATH (
    call :log [OK] NEXORA-MATH 1.4 model
) else (
    call :log [ERROR] NEXORA-MATH 1.4 model missing.
    set "FAILED=1"
)

if exist "%ROOT%models\mmproj-nexora-math-1.4.gguf" (
    set "PROJECTOR_PATH=%ROOT%models\mmproj-nexora-math-1.4.gguf"
) else if exist "%ROOT%mmproj-nexora-math-1.4.gguf" (
    set "PROJECTOR_PATH=%ROOT%mmproj-nexora-math-1.4.gguf"
)

if defined PROJECTOR_PATH (
    call :log [OK] Multimodal projector
) else (
    call :log [ERROR] Multimodal projector missing.
    set "FAILED=1"
)

REM ==================================================
REM [4/8] RUNTIME DLL FILES
REM ==================================================

echo.
call :log [4/8] Checking runtime DLL files...

if exist "%ROOT%*.dll" (
    call :log [OK] Runtime DLL files found.
) else if exist "%ROOT%bin\*.dll" (
    call :log [OK] Runtime DLL files found.
) else (
    call :log [ERROR] Runtime DLL files missing.
    set "FAILED=1"
)

REM ==================================================
REM [5/8] CONFIGURATION FILES
REM ==================================================

echo.
call :log [5/8] Checking configuration files...

if exist "%ROOT%system.txt" (
    call :log [OK] System instructions
) else (
    call :log [ERROR] system.txt missing.
    set "FAILED=1"
)

if exist "%ROOT%ui-config.json" (
    call :log [OK] Interface configuration
) else (
    call :log [ERROR] ui-config.json missing.
    set "FAILED=1"
)

REM ==================================================
REM [6/8] APPLICATION LAUNCHERS
REM ==================================================

echo.
call :log [6/8] Checking application launchers...

if exist "%ROOT%Start-NEXORA.bat" (
    call :log [OK] NEXORA start launcher
) else (
    call :log [ERROR] Start-NEXORA.bat missing.
    set "FAILED=1"
)

if exist "%ROOT%Stop-NEXORA.bat" (
    call :log [OK] NEXORA stop launcher
) else (
    call :log [ERROR] Stop-NEXORA.bat missing.
    set "FAILED=1"
)

REM ==================================================
REM [7/8] APPLICATION FOLDERS
REM ==================================================

echo.
call :log [7/8] Checking application folders...

if not exist "%ROOT%backend" mkdir "%ROOT%backend"
if not exist "%ROOT%frontend" mkdir "%ROOT%frontend"
if not exist "%ROOT%data" mkdir "%ROOT%data"
if not exist "%ROOT%logs" mkdir "%ROOT%logs"

if exist "%ROOT%backend\" (
    call :log [OK] Backend folder
) else (
    call :log [ERROR] Backend folder unavailable.
    set "FAILED=1"
)

if exist "%ROOT%frontend\" (
    call :log [OK] Frontend folder
) else (
    call :log [ERROR] Frontend folder unavailable.
    set "FAILED=1"
)

if exist "%ROOT%data\" (
    call :log [OK] Data folder
) else (
    call :log [ERROR] Data folder unavailable.
    set "FAILED=1"
)

if exist "%ROOT%logs\" (
    call :log [OK] Logs folder
) else (
    call :log [ERROR] Logs folder unavailable.
    set "FAILED=1"
)

REM ==================================================
REM [8/8] PORT DETECTION
REM ==================================================

echo.
call :log [8/8] Checking local server port 8080...

for /f "delims=" %%A in ('powershell -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='SilentlyContinue'; $c=@(Get-NetTCPConnection -LocalPort 8080 -State Listen); if($c.Count -eq 0){'FREE'; exit}; $ids=@(); foreach($x in $c){if($ids -notcontains $x.OwningProcess){$ids+= $x.OwningProcess}}; $expected=[IO.Path]::GetFullPath((Join-Path $env:ROOT 'llama-server.exe')); $model=[IO.Path]::GetFileName($env:MODEL_PATH); $other=$false; $unknown=$false; foreach($id in $ids){$p=Get-CimInstance Win32_Process -Filter ('ProcessId = '+$id); if(!$p -or !$p.ExecutablePath -or !$p.CommandLine){$unknown=$true; continue}; $exe=[IO.Path]::GetFullPath($p.ExecutablePath); $cmd=$p.CommandLine; if(![string]::Equals($exe,$expected,[StringComparison]::OrdinalIgnoreCase) -or $cmd -notmatch '--port\s+8080' -or $cmd -notlike ('*'+$model+'*')){$other=$true}}; if($other){'OTHER'} elseif($unknown){'UNKNOWN'} else {'NEXORA'}" 2^>nul') do set "PORT_STATUS=%%A"

if /i "%PORT_STATUS%"=="FREE" (
    call :log [OK] Port 8080 is available.
    call :log NEXORA can start normally.
)

if /i "%PORT_STATUS%"=="NEXORA" (
    call :log [OK] NEXORA-MATH is already running.
    call :log Its own llama-server.exe is using port 8080.
    call :log No action is required.
)

if /i "%PORT_STATUS%"=="OTHER" (
    call :log [WARNING] Another application is using port 8080.
    call :log Process information:

    powershell -NoProfile -Command "$ErrorActionPreference='SilentlyContinue'; $c=@(Get-NetTCPConnection -LocalPort 8080 -State Listen); $ids=@(); foreach($x in $c){if($ids -notcontains $x.OwningProcess){$ids+= $x.OwningProcess}}; foreach($id in $ids){$p=Get-CimInstance Win32_Process -Filter ('ProcessId = '+$id); if($p){Write-Host ('PID: '+$id); Write-Host ('Process: '+$p.Name); Write-Host ('Path: '+$p.ExecutablePath); Write-Host ''}}"
)

if /i "%PORT_STATUS%"=="UNKNOWN" (
    call :log [WARNING] Could not reliably identify the process using port 8080.
    call :log Check port 8080 manually if NEXORA cannot start.
)

REM ==================================================
REM FINAL INSTALLATION REPORT
REM ==================================================

echo.
call :log ==================================================

if "%FAILED%"=="0" goto SETUP_SUCCESS

call :log SETUP FAILED
call :log ==================================================
call :log Some required files or checks are missing.
call :log Review the setup report for details.

echo.
echo ==================================================
echo              SETUP FAILED
echo ==================================================
echo.
echo Review the setup report:
echo %LOG_FILE%
echo.
echo Press any key to close setup.
pause >nul
exit /b 1

:SETUP_SUCCESS

call :log SETUP SUCCESSFUL
call :log ==================================================
call :log
call :log NEXORA-MATH 1.4 passed its installation checks.
call :log
call :log Your application is ready to use.
call :log
call :log TO START NEXORA:
call :log Double-click Start-NEXORA.bat
call :log
call :log TO STOP NEXORA:
call :log Double-click Stop-NEXORA.bat
call :log
call :log WEB INTERFACE:
call :log http://127.0.0.1:8080
call :log
call :log Setup report:
call :log %LOG_FILE%

echo.
echo ==================================================
echo              SETUP SUCCESSFUL
echo ==================================================
echo.
echo NEXORA-MATH 1.4 passed its installation checks.
echo.
echo Your application is ready to use.
echo.
echo TO START NEXORA:
echo Double-click Start-NEXORA.bat
echo.
echo TO STOP NEXORA:
echo Double-click Stop-NEXORA.bat
echo.
echo WEB INTERFACE:
echo http://127.0.0.1:8080
echo.
echo Setup report:
echo %LOG_FILE%
echo.
echo Press any key to close setup.
pause >nul

exit /b 0

REM ==================================================
REM LOGGING FUNCTION
REM ==================================================

:log
echo(%*
>>"%LOG_FILE%" echo(%*
goto :eof
