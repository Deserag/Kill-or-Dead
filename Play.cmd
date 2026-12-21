@echo off
setlocal
cd /d "%~dp0"
set "KOD_DIR=%LOCALAPPDATA%\KillOrDeadBuild"
set "KOD_EXE=%KOD_DIR%\Godot_v4.5.1-stable_win64.exe"
if not exist "project.godot" goto failed
if exist "%KOD_EXE%" goto run
echo Downloading Godot 4.5.1 from the official GitHub release...
if not exist "%KOD_DIR%" mkdir "%KOD_DIR%"
curl.exe -fL --retry 3 "https://github.com/godotengine/godot/releases/download/4.5.1-stable/Godot_v4.5.1-stable_win64.exe.zip" -o "%KOD_DIR%\engine.zip"
if errorlevel 1 goto failed
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; Expand-Archive -LiteralPath (Join-Path $env:KOD_DIR 'engine.zip') -DestinationPath $env:KOD_DIR -Force"
if errorlevel 1 goto failed
:run
if /i "%~1"=="--verify" goto verify
"%KOD_EXE%" --path "." --rendering-method gl_compatibility --log-file "%KOD_DIR%\last-run.log"
if not errorlevel 1 exit /b 0
:failed
echo Extract the complete ZIP first. Check internet access and %KOD_DIR%\last-run.log
pause
exit /b 1

:verify
"%KOD_DIR%\Godot_v4.5.1-stable_win64_console.exe" --headless --path "." -- smoke
exit /b %errorlevel%
