@echo off
setlocal
pushd "%~dp0" || exit /b 1
set "buildConfig=%~1"
if not defined buildConfig set "buildConfig=Release"
set "vswhere=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
if not exist "%vswhere%" (
  echo Visual Studio Installer vswhere.exe was not found.
  popd
  exit /b 1
)
set "msbuild="
for /f "usebackq delims=" %%M in (`"%vswhere%" -latest -products * -requires Microsoft.Component.MSBuild Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -find MSBuild\**\Bin\amd64\MSBuild.exe`) do set "msbuild=%%M"
if not defined msbuild (
  echo Install Visual Studio 2022 or newer with Desktop development with C++.
  popd
  exit /b 1
)
"%msbuild%" "SOSD_Project.sln" /m:1 /nr:false /t:Build /p:Configuration=%buildConfig% /p:Platform=x64 /verbosity:minimal
set "code=%errorlevel%"
popd
exit /b %code%
