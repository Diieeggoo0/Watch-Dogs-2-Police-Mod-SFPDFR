@echo off
chcp 65001 >nul
title SFPDFR - Watch Dogs 2 Police Mod v1.0.0 - Installer
setlocal EnableDelayedExpansion

set "SCRIPT_DIR=%~dp0"
set "MOD_SRC=%SCRIPT_DIR%sfpd-first-response"

if not exist "%MOD_SRC%\main.lua" (
    echo [ERROR] Folder "sfpd-first-response\" not found next to this installer.
    pause
    exit /b 1
)

tasklist /FI "IMAGENAME eq WatchDogs2.exe" 2>nul | find /I "WatchDogs2.exe" >nul
if not errorlevel 1 (
    echo [ERROR] WatchDogs2.exe is currently running. Please close the game first.
    pause
    exit /b 1
)

cls
echo ====================================================================
echo         SFPDFR - WATCH DOGS 2 POLICE MOD (LSPDFR) v1.0.0
echo                      1-CLICK INSTALLER (PC)
echo ====================================================================
echo.

set "GAME_DIR="
for %%P in (
    "C:\Program Files (x86)\Ubisoft\Ubisoft Game Launcher\games\WATCH_DOGS2"
    "C:\Program Files (x86)\Steam\steamapps\common\WATCH_DOGS2"
    "C:\Program Files\Epic Games\WATCH_DOGS2"
    "D:\Games\WATCH_DOGS2"
    "D:\Juegos\WATCH_DOGS2"
    "D:\[Juegos]\WATCH_DOGS2"
    "E:\Games\WATCH_DOGS2"
    "E:\Juegos\WATCH_DOGS2"
) do (
    if exist "%%~P\bin\WatchDogs2.exe" (
        set "GAME_DIR=%%~P"
        goto FOUND
    )
)

set /p "GAME_DIR=Enter or drag your WATCH_DOGS2 folder path here: "
set "GAME_DIR=%GAME_DIR:"=%"
if not exist "%GAME_DIR%\bin\WatchDogs2.exe" (
    echo [ERROR] WatchDogs2.exe not found in "%GAME_DIR%\bin\".
    pause
    exit /b 1
)

:FOUND
echo [OK] Found Watch Dogs 2: %GAME_DIR%
set "DST=%GAME_DIR%\bin\ScriptHook\data\scripts\sfpd-first-response"
if not exist "%GAME_DIR%\bin\ScriptHook\data\scripts" (
    echo [WARNING] Nomad ScriptHook r185 folder not found in "%GAME_DIR%\bin\ScriptHook\".
    echo Make sure Nomad ScriptHook r185 is installed before launching the game!
    mkdir "%GAME_DIR%\bin\ScriptHook\data\scripts" >nul 2>&1
)

robocopy "%MOD_SRC%" "%DST%" /E /R:1 /W:1 /NFL /NDL /NJH /NJS /NC /NS >nul
echo.
echo ====================================================================
echo  [OK] SFPDFR installed to:
echo  %DST%
echo ====================================================================
echo  Controls in-game (launch with -eac_launcher):
echo    [E]  Interact at any Police Station (Civic Center, Oakland PD...)
echo    [F5] Open / Close SFPD First Response Menu anywhere
echo    [Y]  Request Radio Callout  |  [N] Cancel Callout
echo    [G]  10-11 Traffic Stop / Arrest  |  [K] Code 3 Siren & Lights
echo ====================================================================
echo.
pause
exit /b 0
