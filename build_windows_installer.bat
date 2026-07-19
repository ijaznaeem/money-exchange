@echo off
setlocal EnableExtensions

cd /d "%~dp0"

set "ISS_FILE=%CD%\packaging\windows_installer.iss"
set "VC_REDIST=%CD%\packaging\vc_redist.x64.exe"
set "OUTPUT_FILE=%CD%\installer\AkmalCurrencyExchange-Setup-1.0.0-x64.exe"

echo.
echo ============================================================
echo   Akmal Currency Exchange - Windows Installer Build
echo ============================================================
echo.

where flutter >nul 2>&1
if errorlevel 1 (
  echo ERROR: Flutter was not found in PATH.
  echo Install Flutter or add its bin directory to PATH, then try again.
  exit /b 1
)

if not exist "%ISS_FILE%" (
  echo ERROR: Inno Setup script was not found:
  echo %ISS_FILE%
  exit /b 1
)

if not exist "%VC_REDIST%" (
  echo ERROR: Microsoft Visual C++ Redistributable was not found:
  echo %VC_REDIST%
  exit /b 1
)

set "ISCC="
where ISCC.exe >nul 2>&1
if not errorlevel 1 set "ISCC=ISCC.exe"

if not defined ISCC if exist "%LOCALAPPDATA%\Programs\Inno Setup 6\ISCC.exe" set "ISCC=%LOCALAPPDATA%\Programs\Inno Setup 6\ISCC.exe"
if not defined ISCC if exist "%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe" set "ISCC=%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe"
if not defined ISCC if exist "%ProgramFiles%\Inno Setup 6\ISCC.exe" set "ISCC=%ProgramFiles%\Inno Setup 6\ISCC.exe"

if not defined ISCC (
  echo ERROR: Inno Setup 6 was not found.
  echo Download it from https://jrsoftware.org/isdl.php and try again.
  exit /b 1
)

echo [1/2] Building the Flutter Windows release...
call flutter build windows --release
if errorlevel 1 (
  echo.
  echo ERROR: Flutter Windows release build failed.
  exit /b 1
)

echo.
echo [2/2] Creating the Windows installer...
"%ISCC%" "%ISS_FILE%"
if errorlevel 1 (
  echo.
  echo ERROR: Inno Setup compilation failed.
  exit /b 1
)

if not exist "%OUTPUT_FILE%" (
  echo.
  echo ERROR: Build completed, but the expected installer was not found:
  echo %OUTPUT_FILE%
  exit /b 1
)

echo.
echo ============================================================
echo   BUILD SUCCESSFUL
echo ============================================================
echo Installer:
echo %OUTPUT_FILE%
echo.

exit /b 0
