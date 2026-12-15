@echo off
setlocal
if not exist "%~dp0bin\Release\SOSD.exe" (
  call "%~dp0windows\build.cmd"
  if errorlevel 1 (
    pause
    exit /b 1
  )
)
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0windows\run-interactive-search.ps1"
set "status=%errorlevel%"
if not "%status%"=="0" pause
exit /b %status%
