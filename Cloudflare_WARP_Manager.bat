@echo off
setlocal EnableExtensions DisableDelayedExpansion
title Cloudflare WARP Manager - v1.0.0
color 07
set "ESC="
set "RST=%ESC%[0m"
set "CY=%ESC%[96m"
set "OR=%ESC%[38;5;208m"
set "GR=%ESC%[92m"
set "YL=%ESC%[93m"
set "RD=%ESC%[91m"
set "DIM=%ESC%[90m"
set "SVC=CloudflareWARP"
set "GUI=Cloudflare WARP.exe"
set "SNAP=%TEMP%\warp-manager-%RANDOM%-%RANDOM%.txt"

:: Administrator rights are required for service control.
fltmc.exe >nul 2>&1
if errorlevel 1 (
    echo %YL%Administrator permission required.%RST%
    echo Right-click this BAT file and select Run as administrator.
    pause
    exit /b 1
)

:: Find the official installation, including alternate Program Files paths.
set "DIR=%ProgramFiles%\Cloudflare\Cloudflare WARP"
if not exist "%DIR%\%GUI%" if defined ProgramW6432 set "DIR=%ProgramW6432%\Cloudflare\Cloudflare WARP"
if not exist "%DIR%\%GUI%" if defined ProgramFiles(x86) set "DIR=%ProgramFiles(x86)%\Cloudflare\Cloudflare WARP"
if not exist "%DIR%\%GUI%" (
    echo %RD%WARP GUI not found in the standard installation folders.%RST%
    pause
    exit /b 1
)
set "CLI=%DIR%\warp-cli.exe"
if not exist "%CLI%" (
    echo %RD%warp-cli.exe not found. Check your WARP installation.%RST%
    pause
    exit /b 1
)
sc.exe query "%SVC%" >nul 2>&1
if errorlevel 1 (
    echo %RD%CloudflareWARP service not found or inaccessible.%RST%
    echo Check the service name in services.msc.
    pause
    exit /b 1
)

:: Opening the manager starts WARP normally, without forcing a connection.
call :header
echo %CY%  Initializing on-demand session...%RST%
call :start_gui
if errorlevel 1 call :hold

:menu
call :header
call :read_service
call :snapshot
if errorlevel 1 (
    echo %YL%  Process status: unavailable. RAM cannot be verified.%RST%
) else (
    if "%STATE%"=="1" (
        call :show_off
    ) else (
        if "%STATE%"=="4" (echo %GR%  Service: RUNNING%RST%) else (echo %YL%  Service: pending or unknown%RST%)
    )
)
if "%STATE%"=="4" (
    echo.
    "%CLI%" status
)
echo.
echo %DIM%  WARP process memory - Windows tasklist:%RST%
if exist "%SNAP%" findstr /I /L /C:"Cloudflare WARP.exe" /C:"warp-svc.exe" /C:"warp-cli.exe" /C:"warp-dex.exe" /C:"warp-diag.exe" "%SNAP%"
echo.
echo %CY%  +----------------------------------------------------------+%RST%
echo %CY%  ^|%RST%  %GR%[1]%RST% Start service / Open WARP app                       %CY%^|%RST%
echo %CY%  ^|%RST%  %GR%[2]%RST% Connect WARP                                         %CY%^|%RST%
echo %CY%  ^|%RST%  %YL%[3]%RST% Disconnect WARP ^(keep running^)                     %CY%^|%RST%
echo %CY%  ^|%RST%  %RD%[4]%RST% Full stop ^(release WARP process RAM^)                %CY%^|%RST%
echo %CY%  ^|%RST%  %CY%[R]%RST% Refresh status                                       %CY%^|%RST%
echo %CY%  ^|%RST%  %RD%[Q]%RST% Full stop and exit manager                           %CY%^|%RST%
echo %CY%  +----------------------------------------------------------+%RST%
echo %DIM%  Use Q to exit safely. Do not close with the window X.%RST%
echo.
choice /C 1234RQ /N /M "  Select an option: "
if errorlevel 255 goto menu
if errorlevel 6 goto do_quit
if errorlevel 5 goto menu
if errorlevel 4 goto do_stop
if errorlevel 3 goto do_disconnect
if errorlevel 2 goto do_connect
if errorlevel 1 goto do_start
goto menu

:do_start
call :start_gui
call :hold
goto menu

:do_connect
call :start_service
if errorlevel 1 goto action_done
echo %CY%  Requesting WARP connection...%RST%
"%CLI%" connect
if errorlevel 1 echo %RD%  Connection request failed. See output above.%RST%
"%CLI%" status
goto action_done

:do_disconnect
call :read_service
if not "%STATE%"=="4" (
    echo %YL%  Service is not running. Nothing to disconnect.%RST%
    goto action_done
)
"%CLI%" disconnect
if errorlevel 1 echo %RD%  Disconnect request failed. See output above.%RST%
"%CLI%" status
goto action_done

:do_stop
call :full_stop
goto action_done

:do_quit
call :full_stop
if errorlevel 1 (
    echo %RD%  Shutdown not verified. Manager will remain open.%RST%
    goto action_done
)
if exist "%SNAP%" del /q "%SNAP%" >nul 2>&1
echo %GR%  Goodbye. WARP service and checked processes are stopped.%RST%
timeout /t 2 /nobreak >nul
exit /b 0

:action_done
call :hold
goto menu

:header
cls
echo %CY%  +==========================================================+%RST%
echo %CY%  ^|%RST%              %OR%CLOUDFLARE WARP MANAGER%RST%                      %CY%^|%RST%
echo %CY%  ^|%RST%              %DIM%1.1.1.1 / ON-DEMAND MODE%RST%                       %CY%^|%RST%
echo %CY%  +==========================================================+%RST%
echo %DIM%   v1.0.0  /  Windows  /  Manual control%RST%
echo.
exit /b 0

:hold
echo.
echo %DIM%  Press any key to return to the dashboard...%RST%
pause >nul
exit /b 0

:read_service
set "STATE="
for /f "tokens=3" %%S in ('sc.exe query "%SVC%" ^| findstr /R /C:"STATE *:"') do set "STATE=%%S"
if not defined STATE exit /b 1
exit /b 0

:read_start_type
set "STARTTYPE="
for /f "tokens=3" %%S in ('sc.exe qc "%SVC%" ^| findstr /R /C:"START_TYPE *:"') do set "STARTTYPE=%%S"
if not defined STARTTYPE exit /b 1
exit /b 0

:snapshot
if exist "%SNAP%" del /q "%SNAP%" >nul 2>&1
tasklist.exe /FO TABLE /NH >"%SNAP%" 2>nul
if errorlevel 1 (
    if exist "%SNAP%" del /q "%SNAP%" >nul 2>&1
    exit /b 1
)
if not exist "%SNAP%" exit /b 1
exit /b 0

:show_off
call :read_start_type
findstr /I /L /C:"Cloudflare WARP.exe" /C:"warp-svc.exe" /C:"warp-cli.exe" /C:"warp-dex.exe" /C:"warp-diag.exe" "%SNAP%" >nul
if errorlevel 2 (
    echo %YL%  Service stopped - process status unknown.%RST%
    exit /b 1
)
if not errorlevel 1 (
    echo %YL%  Service stopped - WARP processes still detected.%RST%
    exit /b 1
)
if not "%STARTTYPE%"=="4" (
    echo %YL%  Service stopped - startup is not disabled.%RST%
    exit /b 1
)
echo %GR%  Service: OFF / Startup: DISABLED / Checked RAM: 0 KB%RST%
exit /b 0

:start_gui
call :start_service
if errorlevel 1 exit /b 1
:: The GUI is normally a single-instance tray app.
echo %CY%  Opening Cloudflare WARP...%RST%
start "" "%DIR%\%GUI%"
if errorlevel 1 (
    echo %RD%  Could not launch the GUI. Service may still be running.%RST%
    exit /b 1
)
echo %GR%  Service ready. Use the WARP tray icon to open its panel.%RST%
exit /b 0

:start_service
:: Enable on demand only while in use. This is not automatic startup.
sc.exe config "%SVC%" start= demand >nul
if errorlevel 1 (
    echo %RD%  Could not enable the WARP service.%RST%
    exit /b 1
)
call :read_service
if "%STATE%"=="4" exit /b 0
if "%STATE%"=="3" (
    call :wait_for 1
    if errorlevel 1 exit /b 1
)
call :read_service
if "%STATE%"=="1" sc.exe start "%SVC%" >nul 2>&1
call :wait_for 4
if errorlevel 1 (
    echo %RD%  Service did not reach RUNNING. Inspect services.msc.%RST%
    exit /b 1
)
echo %GR%  WARP service started.%RST%
exit /b 0

:wait_for
set "WANT=%~1"
for /l %%T in (1,1,25) do (
    call :check_state "%WANT%"
    if not errorlevel 1 exit /b 0
    timeout /t 1 /nobreak >nul
)
exit /b 1

:check_state
call :read_service
if "%STATE%"=="%~1" exit /b 0
exit /b 1

:full_stop
echo.
echo %CY%  [1/4] Disconnecting the WARP tunnel...%RST%
call :read_service
if "%STATE%"=="4" (
    "%CLI%" disconnect
    if errorlevel 1 echo %YL%  Disconnect not confirmed; attempting normal service shutdown.%RST%
)
echo %CY%  [2/4] Disabling automatic service activation...%RST%
sc.exe config "%SVC%" start= disabled >nul
if errorlevel 1 echo %YL%  Could not disable service startup; verification will check again.%RST%
echo %CY%  [3/4] Closing GUI and stopping service...%RST%
:: First request normal GUI termination; force only the WARP GUI if necessary.
taskkill.exe /IM "%GUI%" >nul 2>&1
call :read_service
if not "%STATE%"=="1" if not "%STATE%"=="3" sc.exe stop "%SVC%" >nul 2>&1
call :wait_for 1
if errorlevel 1 (
    echo %RD%  Service did not stop. The daemon will NOT be force-killed.%RST%
    exit /b 1
)
taskkill.exe /F /IM "%GUI%" >nul 2>&1
echo %CY%  [4/4] Verifying service and process shutdown...%RST%
:: Give normal service cleanup time to finish; check rather than assume.
for /l %%T in (1,1,6) do (
    call :verify_off
    if not errorlevel 1 goto stopped_ok
    timeout /t 1 /nobreak >nul
)
echo %RD%  Full shutdown could not be verified.%RST%
call :read_service
call :read_start_type
echo   Service state code: %STATE%  ^(1 = stopped^)
echo   Startup type code: %STARTTYPE%  ^(4 = disabled^)
if exist "%SNAP%" findstr /I /L /C:"Cloudflare WARP.exe" /C:"warp-svc.exe" /C:"warp-cli.exe" /C:"warp-dex.exe" /C:"warp-diag.exe" "%SNAP%"
echo   Close any remaining WARP diagnostics and try again.
exit /b 1

:stopped_ok
echo %GR%  VERIFIED: WARP service stopped and startup disabled.%RST%
echo %GR%  VERIFIED: 0 KB from checked WARP processes.%RST%
exit /b 0

:verify_off
call :read_service
if not "%STATE%"=="1" exit /b 1
call :read_start_type
if not "%STARTTYPE%"=="4" exit /b 1
call :snapshot
if errorlevel 1 exit /b 1
findstr /I /L /C:"Cloudflare WARP.exe" /C:"warp-svc.exe" /C:"warp-cli.exe" /C:"warp-dex.exe" /C:"warp-diag.exe" "%SNAP%" >nul
if errorlevel 2 exit /b 1
if errorlevel 1 exit /b 0
exit /b 1
