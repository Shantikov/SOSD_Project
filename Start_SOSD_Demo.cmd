@echo off
setlocal
if not exist "%~dp0bin\Release\SOSD.exe" (
  call "%~dp0windows\build.cmd"
  if errorlevel 1 (
    pause
    exit /b 1
  )
)
chcp 65001 >nul
call "%~dp0windows\run-demo.cmd"
set "status=%errorlevel%"
echo 아무 키나 누르면 창이 닫힙니다.
pause >nul
exit /b %status%
