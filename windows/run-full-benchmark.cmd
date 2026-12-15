@echo off
setlocal
pushd "%~dp0" || exit /b 1
if not exist "run-benchmarks.ps1" (
  echo Missing run-benchmarks.ps1.
  popd
  exit /b 1
)
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File ".\run-benchmarks.ps1" %*
set "code=%errorlevel%"
popd
exit /b %code%
