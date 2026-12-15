@echo off
setlocal
chcp 65001 >nul
pushd "%~dp0.." || exit /b 1
if not exist "bin\Release\SOSD.exe" (
  echo bin\Release\SOSD.exe 파일을 찾을 수 없습니다. Release x64로 빌드해 주세요.
  popd
  exit /b 1
)
set "dataset=data\demo_uint32"
if exist "data\books_10M_uint32" set "dataset=data\books_10M_uint32"
if exist "data\books_200M_uint32" set "dataset=data\books_200M_uint32"
echo 사용 데이터  %dataset%
if not exist "data\demo_expected.txt" goto failed
for /f "eol=# tokens=1,2" %%K in (data\demo_expected.txt) do (
  call :check %%K %%L
  if errorlevel 1 goto failed
)
echo 데모 검사를 통과했습니다. 예상 결과는 data\demo_expected.txt에 있습니다.
popd
exit /b 0
:check
set "actual="
for /f "delims=" %%R in ('bin\Release\SOSD.exe find "%dataset%" %1') do set "actual=%%R"
echo 키=%1 결과=%actual% 예상=%2
if not "%actual%"=="%2" exit /b 1
exit /b 0
:failed
echo 데모 검사에 실패했습니다.
popd
exit /b 1
