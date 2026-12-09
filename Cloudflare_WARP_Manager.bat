@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Cloudflare WARP Manager - v1.1.0
color 07

:: ---------------------------------------------------------------------------
:: Display options
::   ASCII_MODE=1  -> plain + - | borders (use if box lines look like letters)
:: ---------------------------------------------------------------------------
set "ASCII_MODE=0"
if defined WARP_ASCII set "ASCII_MODE=%WARP_ASCII%"

:: Create the ESC character (needed for colors and line drawing).
set "ESC="
for /f "delims=" %%E in ('forfiles /p "%~dp0." /m "%~nx0" /c "cmd /c echo 0x1B" 2^>nul') do set "ESC=%%E"
if not defined ESC for /f "delims=" %%E in ('powershell -NoProfile -Command "[char]27" 2^>nul') do set "ESC=%%E"

set "RST=%ESC%[0m"
set "BOLD=%ESC%[1m"
set "DIM=%ESC%[90m"
set "CY=%ESC%[96m"
set "OR=%ESC%[38;5;208m"
set "GR=%ESC%[92m"
set "YL=%ESC%[93m"
set "RD=%ESC%[91m"
set "MG=%ESC%[95m"
set "WH=%ESC%[97m"
set "BAN=%ESC%[48;5;208m%ESC%[30m"
set "BGG=%ESC%[42m%ESC%[30m"
set "BGY=%ESC%[43m%ESC%[30m"
set "BGX=%ESC%[100m%ESC%[97m"

:: Box glyphs: DEC line drawing by default, ASCII fallback.
set "DON=%ESC%(0"
set "DOFF=%ESC%(B"
set "G_TL=l"
set "G_TR=k"
set "G_BL=m"
set "G_BR=j"
set "G_H=q"
set "G_V=x"
if "%ASCII_MODE%"=="1" (set "DON=") & (set "DOFF=") & (set "G_TL=+") & (set "G_TR=+") & (set "G_BL=+") & (set "G_BR=+") & (set "G_H=-") & (set "G_V=|")

:: Width helpers: SPC = run of spaces, HL = horizontal rule (58 cells).
set "SPC="
for /l %%i in (1,1,70) do set "SPC=!SPC! "
set "HL="
for /l %%i in (1,1,58) do set "HL=!HL!!G_H!"

set "SVC=CloudflareWARP"
set "GUI=Cloudflare WARP.exe"
set "SNAP=%TEMP%\warp-manager-%RANDOM%-%RANDOM%.txt"
set "STATF=%TEMP%\warp-status-%RANDOM%-%RANDOM%.txt"
set "SNAP_OK=0"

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
call :read_start_type
call :snapshot
if errorlevel 1 (set "SNAP_OK=0") else (set "SNAP_OK=1")
set "I=0" & set "TOTKB=0" & set "PCOUNT=0"
if "!SNAP_OK!"=="1" call :build_memory
set "WS1=" & set "WS2="
if "!STATE!"=="4" call :get_tunnel
call :draw_status
call :draw_memory
call :draw_controls
<nul set /p "=  %YL%>%RST% %GR%Select an option%RST% %DIM%[1-4, R, Q]%RST% : "
choice /C 1234RQ /N >nul
echo.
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
if exist "%STATF%" del /q "%STATF%" >nul 2>&1
echo %GR%  Goodbye. WARP service and checked processes are stopped.%RST%
timeout /t 2 /nobreak >nul
exit /b 0

:action_done
call :hold
goto menu

:: ===========================================================================
:: Layout helpers (inner box width = 58 cells)
:: ===========================================================================

:header
cls
call :boxcolor "%OR%"
echo.
echo   %BC%%DON%%G_TL%!HL!%G_TR%%DOFF%%RST%
call :ctr "%BAN%" "CLOUDFLARE WARP MANAGER"
call :ctr "%DIM%" "1.1.1.1  /  ON-DEMAND MODE"
call :ctr "%DIM%" "v1.1.0  /  Windows  /  Manual control"
call :bottom
exit /b 0

:boxcolor
set "BC=%~1"
set "VL=%~1%DON%%G_V%%DOFF%%RST%"
exit /b 0

:slen
set "LEN=0"
for /l %%i in (0,1,70) do if not "!S:~%%i,1!"=="" set /a "LEN=%%i+1"
exit /b 0

:sect
set "S= %~1 "
call :slen
set /a "RQ=57-LEN"
echo   %BC%%DON%%~2%G_H%%DOFF%%RST%%~4!S!%RST%%BC%%DON%!HL:~0,%RQ%!%~3%DOFF%%RST%
exit /b 0

:bottom
echo   %BC%%DON%%G_BL%!HL!%G_BR%%DOFF%%RST%
exit /b 0

:ctr
set "S=%~2"
call :slen
set /a "LP=(58-LEN)/2, RP=58-LEN-LP"
echo   %VL%%~1!SPC:~0,%LP%!%~2!SPC:~0,%RP%!%RST%%VL%
exit /b 0

:trow
set "T=%~2%SPC%"
echo   %VL%  %~1!T:~0,56!%RST%%VL%
exit /b 0

:vrow
set "A=%~1%SPC%"
set "V=%~3%SPC%%SPC%"
echo   %VL%  %DIM%!A:~0,12!%RST%%~2!V:~0,44!%RST%%VL%
exit /b 0

:brow
set "A=%~1%SPC%"
set "S=%~3"
call :slen
set /a "RP=44-LEN"
echo   %VL%  %DIM%!A:~0,12!%RST%%~2%~3%RST%!SPC:~0,%RP%!%VL%
exit /b 0

:mrow2
set "L1=%~3%SPC%"
set "L2=%~6%SPC%"
echo   %VL% %~1[%~2]%RST% !L1:~0,24! %~4[%~5]%RST% !L2:~0,24!%VL%
exit /b 0

:fmt
:: KB -> MB with one decimal (rounded) in OUT.
set /a "T10=(%~1*10+512)/1024"
set /a "FW=T10/10, FF=T10%%10"
set "OUT=!FW!.!FF!"
exit /b 0

:bar
:: 12-cell share bar for KB %1 relative to TOTKB.
set /a "BF=%~1*12/TOTKB"
if %~1 gtr 0 if !BF! lss 1 set "BF=1"
set /a "BG=12-BF"
set "BF_S="
set "BG_S="
for /l %%b in (1,1,!BF!) do set "BF_S=!BF_S! "
for /l %%b in (1,1,!BG!) do set "BG_S=!BG_S! "
set "BAR=%ESC%[46m!BF_S!%ESC%[100m!BG_S!%RST%"
exit /b 0

:: ===========================================================================
:: Dashboard panels
:: ===========================================================================

:draw_status
call :boxcolor "%CY%"
call :sect "STATUS" "%G_TL%" "%G_TR%" "%WH%"
if "!STATE!"=="4" (
    call :brow "Service" "%BGG%" " RUNNING "
) else if "!STATE!"=="1" (
    call :brow "Service" "%BGX%" " STOPPED "
) else (
    call :brow "Service" "%BGY%" " PENDING "
)
call :startup_text
call :vrow "Startup" "!SC!" "!ST!"
if "!STATE!"=="4" (
    call :tunnel_color
    call :vrow "Tunnel" "!TNC!" "!WS1!"
    call :vrow "Reason" "%DIM%" "!WS2!"
) else (
    call :vrow "Tunnel" "%DIM%" "Not running"
    call :verdict
    call :vrow "Result" "!VC!" "!VT!"
)
call :bottom
exit /b 0

:startup_text
set "ST=Unknown"
set "SC=%YL%"
if "!STARTTYPE!"=="4" (set "ST=Disabled") & (set "SC=%GR%")
if "!STARTTYPE!"=="3" (set "ST=On demand") & (set "SC=%CY%")
if "!STARTTYPE!"=="2" (set "ST=Automatic") & (set "SC=%YL%")
exit /b 0

:tunnel_color
set "TNC=%WH%"
if not defined WS1 exit /b 0
if /I not "!WS1:Disconnected=!"=="!WS1!" (set "TNC=%YL%") else if /I not "!WS1:Connected=!"=="!WS1!" set "TNC=%GR%"
exit /b 0

:verdict
set "VC=%YL%"
set "VT=Service pending or unknown"
if not "!STATE!"=="1" exit /b 0
set "VT=Process list unavailable"
if "!SNAP_OK!"=="0" exit /b 0
set "VT=Stopped - WARP processes still running"
if !PCOUNT! gtr 0 exit /b 0
set "VT=Stopped - startup not disabled"
if not "!STARTTYPE!"=="4" exit /b 0
set "VC=%GR%"
set "VT=Fully stopped - 0.0 MB in use"
exit /b 0

:draw_memory
call :boxcolor "%MG%"
call :sect "MEMORY USAGE" "%G_TL%" "%G_TR%" "%WH%"
call :mem_body
call :bottom
exit /b 0

:mem_body
if "!SNAP_OK!"=="0" (
    call :trow "%YL%" "Process list unavailable - RAM cannot be verified"
    exit /b 0
)
if !I! equ 0 (
    call :trow "%GR%" "No WARP processes running"
    call :memtotal
    exit /b 0
)
call :memhead
for /l %%i in (1,1,!I!) do call :memrow %%i
call :memtotal
exit /b 0

:memhead
set "X1=PROCESS%SPC%"
set "X2=%SPC%CNT"
set "X3=%SPC%MEMORY"
set "X4=SHARE%SPC%"
echo   %VL%  %DIM%!X1:~0,24!!X2:~-4!  !X3:~-11!  !X4:~0,12! %RST%%VL%
exit /b 0

:memrow
set "X1=!RN%~1!%SPC%"
set "X2=%SPC%x!RC%~1!"
call :fmt !RK%~1!
set "X3=%SPC%!OUT! MB"
call :bar !RK%~1!
echo   %VL%  !X1:~0,24!!X2:~-4!  %WH%!X3:~-11!%RST%  !BAR! %VL%
exit /b 0

:memtotal
call :fmt !TOTKB!
set "TOC=%GR%"
set "TX=light"
if !TOTKB! equ 0 set "TX=idle"
if !TOTKB! geq 153600 (set "TOC=%YL%") & (set "TX=moderate")
if !TOTKB! geq 409600 (set "TOC=%RD%") & (set "TX=heavy")
set "X1=TOTAL%SPC%"
set "X2=%SPC%x!PCOUNT!"
set "X3=%SPC%!OUT! MB"
set "X4=!TX!%SPC%"
echo   %VL%  %DIM%%DON%!HL:~0,54!%DOFF%%RST%  %VL%
echo   %VL%  %BOLD%!X1:~0,24!%RST%!X2:~-4!  %TOC%%BOLD%!X3:~-11!%RST%  %TOC%!X4:~0,12!%RST% %VL%
exit /b 0

:draw_controls
call :boxcolor "%GR%"
call :sect "CONTROLS" "%G_TL%" "%G_TR%" "%WH%"
call :mrow2 "%GR%" 1 "Start / Open WARP app" "%RD%" 4 "Full stop (free RAM)"
call :mrow2 "%GR%" 2 "Connect WARP" "%CY%" R "Refresh status"
call :mrow2 "%YL%" 3 "Disconnect, stay running" "%RD%" Q "Full stop and exit"
call :trow "%DIM%" "Use Q to exit safely. Do not close with the window X."
call :bottom
exit /b 0

:: ===========================================================================
:: Data collection
:: ===========================================================================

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

:get_tunnel
set "WS1="
set "WS2="
"%CLI%" status >"%STATF%" 2>&1
if not exist "%STATF%" exit /b 1
for /f "usebackq tokens=* delims=" %%A in ("%STATF%") do (
    if not defined WS1 (set "WS1=%%A") else if not defined WS2 set "WS2=%%A"
)
exit /b 0

:build_memory
:: Sums the Windows "Mem Usage" (working set) per WARP image name, in KB.
set "I=0"
set "TOTKB=0"
set "PCOUNT=0"
if not exist "%SNAP%" exit /b 1
for %%N in ("Cloudflare WARP.exe" "warp-svc.exe" "warp-cli.exe" "warp-dex.exe" "warp-diag.exe") do (
    set "CNT=0"
    set "KB=0"
    for /f "delims=" %%L in ('findstr /I /B /L /C:"%%~N" "%SNAP%"') do (
        set "LN=%%L"
        set "MF=!LN:~-12!"
        set "DG="
        for /l %%c in (0,1,11) do (
            set "CH=!MF:~%%c,1!"
            if defined CH if "!CH!" geq "0" if "!CH!" leq "9" set "DG=!DG!!CH!"
        )
        if not defined DG set "DG=0"
        set /a "CNT+=1, KB+=DG"
    )
    if !CNT! gtr 0 (
        set /a "I+=1, PCOUNT+=CNT, TOTKB+=KB"
        set "RN!I!=%%~N"
        set "RC!I!=!CNT!"
        set "RK!I!=!KB!"
    )
)
exit /b 0

:print_procs
call :build_memory
if !I! equ 0 (
    echo   %DIM%No WARP processes detected.%RST%
    exit /b 0
)
for /l %%i in (1,1,!I!) do (
    call :fmt !RK%%i!
    echo   !RN%%i!  x!RC%%i!  !OUT! MB
)
exit /b 0

:: ===========================================================================
:: Service control
:: ===========================================================================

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
if exist "%SNAP%" call :print_procs
echo   Close any remaining WARP diagnostics and try again.
exit /b 1

:stopped_ok
echo %GR%  VERIFIED: WARP service stopped and startup disabled.%RST%
echo %GR%  VERIFIED: 0.0 MB from checked WARP processes.%RST%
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
