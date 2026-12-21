@echo off
setlocal
cd /d "%~dp0"
set "ENGINE=%LOCALAPPDATA%\KillOrDeadBuild\Godot_v4.5.1-stable_win64_console.exe"
if not exist "%ENGINE%" (
 echo Run Play.cmd first to install Godot.
 pause
 exit /b 1
)
set "SIZE=1152x648"
if /i "%~1"=="1080p" set "SIZE=1920x1080"
"%ENGINE%" --path "." --disable-vsync --audio-driver Dummy --resolution %SIZE% -- benchmark
echo Results in "%APPDATA%\Godot\app_userdata\Kill or Dead\spiral-benchmark.csv"
pause
