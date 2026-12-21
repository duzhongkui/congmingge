@echo off
setlocal
cd /d "%~dp0"
if not defined GODOT_HOME if exist "%~d0\DevTools\Godot\Godot_v4.8-stable_win64.exe" set "GODOT_HOME=%~d0\DevTools\Godot"
if not defined GODOT_HOME set "GODOT_HOME=E:\DevTools\Godot"
set "JAVA_HOME=%GODOT_HOME%\OpenJDK"
set "ANDROID_HOME=%GODOT_HOME%\SDK"
set "GRADLE_USER_HOME=%GODOT_HOME%\gradle-cache"
set "PATH=%GODOT_HOME%\Python;%JAVA_HOME%\bin;%ANDROID_HOME%\platform-tools;%PATH%"
set "ENGINE=%GODOT_HOME%\Godot_v4.8-stable_win64_console.exe"
if /i "%~1"=="build" goto build
if /i "%~1"=="verify" goto verify
start "" "%GODOT_HOME%\Godot_v4.8-stable_win64.exe" --editor --path game
exit /b
:verify
if not defined GODOT_BIN set "GODOT_BIN=%ENGINE%"
python tools\verify.py
exit /b %errorlevel%
:build
if not exist build mkdir build
python tools\android.py || exit /b 1
call "%ANDROID_HOME%\build-tools\36.1.0\apksigner.bat" verify --verbose build\congmingge-debug.apk
exit /b %errorlevel%
