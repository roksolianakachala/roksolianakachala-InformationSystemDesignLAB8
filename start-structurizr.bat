@echo off
title Structurizr local - DO NOT CLOSE this window while working
rem Structurizr local (lab 8). Stop: Ctrl+C or close this window.
cd /d "%~dp0"
set "JAVA=java"
if exist "%~dp0jdk\bin\java.exe" set "JAVA=%~dp0jdk\bin\java.exe"

rem Already running? Then just open the browser.
curl.exe -s -o NUL -m 3 http://localhost:8080/ && (
  echo Structurizr is already running. Opening the browser...
  start "" "C:\Program Files\Google\Chrome\Application\chrome.exe" --profile-directory="Profile 3" http://localhost:8080
  timeout /t 5 >nul
  exit /b
)

rem Open the browser as soon as the server answers (up to ~3 minutes).
start "" /min "%~dp0wait-and-open.bat"

echo Starting Structurizr... the browser will open by itself when it is ready.
echo Keep this window open while you work.
"%JAVA%" -jar "%~dp0structurizr.war" local "%~dp0data"
pause
