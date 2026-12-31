@echo off
rem Starts Slime Balance. Set GODOT to your Godot 4.7 program if it is not found by itself.
setlocal
cd /d "%~dp0"
if not defined GODOT set "GODOT=%USERPROFILE%\Downloads\Godot_v4.7.2-stable\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (
  echo Godot was not found at "%GODOT%".
  echo Set the GODOT variable to your Godot 4.7 program and try again.
  pause
  exit /b 1
)
if not exist ".godot\imported" "%GODOT%" --headless --import
start "" "%GODOT%" --path .
