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
if /i "%~1"=="reindex" goto verify
start "" "%GODOT_HOME%\Godot_v4.8-stable_win64.exe" --editor --path game
exit /b
:verify
if not defined GODOT_BIN set "GODOT_BIN=%ENGINE%"
if /i "%~1"=="reindex" (
    python tools\verify.py reindex %2
) else (
    python tools\verify.py %2 %3
)
exit /b %errorlevel%
:build
if not exist build mkdir build
python tools\android.py
exit /b %errorlevel%
