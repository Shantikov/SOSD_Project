@echo off
setlocal
chcp 65001 >nul
if "%~1"=="" (
  echo Usage: windows\run-find.cmd key [datafile] [blockSize]
  echo Example: windows\run-find.cmd 54
  exit /b 2
)
set "dataset="
if not "%~2"=="" set "dataset=%~f2"
if "%~3"=="" (set "blockSize=4096") else (set "blockSize=%~3")
pushd "%~dp0.." || exit /b 1
if not defined dataset (
  if exist "data\books_200M_uint32" (
    set "dataset=data\books_200M_uint32"
  ) else if exist "data\books_10M_uint32" (
    set "dataset=data\books_10M_uint32"
  ) else (
    set "dataset=data\demo_uint32"
  )
)
"bin\Release\SOSD.exe" find "%dataset%" "%~1" "%blockSize%"
set "code=%errorlevel%"
popd
exit /b %code%
