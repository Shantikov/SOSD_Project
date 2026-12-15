@echo off
setlocal
chcp 65001 >nul
pushd "%~dp0..\tests" || exit /b 1
"..\bin\Release\BinarySearchTest.exe"
if errorlevel 1 goto failed
"..\bin\Release\SOSDReaderTest.exe"
if errorlevel 1 goto failed
popd
exit /b 0
:failed
popd
exit /b 1
