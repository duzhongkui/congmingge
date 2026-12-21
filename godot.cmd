@echo off
setlocal
cd /d "%~dp0"
set "GODOT_HOME=E:\DevTools\Godot"
set "JAVA_HOME=%GODOT_HOME%\OpenJDK"
set "ANDROID_HOME=%GODOT_HOME%\SDK"
set "GRADLE_USER_HOME=%GODOT_HOME%\gradle-cache"
set "PATH=%JAVA_HOME%\bin;%ANDROID_HOME%\platform-tools;%PATH%"
set "ENGINE=%GODOT_HOME%\Godot_v4.8-stable_win64_console.exe"
if /i "%~1"=="build" goto build
start "" "%GODOT_HOME%\Godot_v4.8-stable_win64.exe" --editor --path game
exit /b
:build
if not exist build mkdir build
python tools\android.py || exit /b 1
call "%ANDROID_HOME%\build-tools\36.1.0\apksigner.bat" verify --verbose build\congmingge-debug.apk
exit /b %errorlevel%
