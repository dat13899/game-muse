@echo off
setlocal
set "PROJ=%~dp0"
if "%PROJ:~-1%"=="\" set "PROJ=%PROJ:~0,-1%"

set "GODOT=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.3-stable_win64.exe"
if not exist "%GODOT%" (
    for %%I in (Godot_v4.3-stable_win64.exe godot.exe) do (
        if not "%%~$PATH:I"=="" set "GODOT=%%~$PATH:I"
    )
)

if not exist "%GODOT%" (
    echo Khong tim thay Godot 4.3 tai:
    echo %GODOT%
    pause
    exit /b 1
)

start "" "%GODOT%" --path "%PROJ%"
