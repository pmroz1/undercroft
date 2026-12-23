@echo off
setlocal
cd /d "%~dp0"
set "engine=%~dp0.tools\engine\Godot_v4.6.1-stable_win64.exe"
if exist "%engine%" (
    start "" "%engine%" --editor --path .
) else (
    godot --editor --path .
    if errorlevel 1 pause
)
