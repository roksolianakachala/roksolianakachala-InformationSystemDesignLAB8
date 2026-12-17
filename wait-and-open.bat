@echo off
rem Helper: waits until Structurizr answers on localhost:8080, then opens the browser.
set /a n=0
:loop
curl.exe -s -o NUL -m 2 http://localhost:8080/
if not errorlevel 1 (
  start "" "C:\Program Files\Google\Chrome\Application\chrome.exe" --profile-directory="Profile 3" http://localhost:8080
  exit
)
set /a n+=1
if %n% GEQ 90 exit
timeout /t 2 /nobreak >nul
goto loop
