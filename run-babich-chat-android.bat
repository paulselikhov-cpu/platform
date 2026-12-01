@echo off
chcp 65001 >nul
setlocal

set "PROJECT_ROOT=%~dp0"
set "UI_DIR=%PROJECT_ROOT%platform-ui"

echo ==========================================
echo Babich Chat Android: build and open project
echo ==========================================
echo.

if not exist "%UI_DIR%\package.json" (
    echo ERROR: platform-ui was not found at "%UI_DIR%".
    goto failed
)

where node >nul 2>&1
if errorlevel 1 (
    echo ERROR: Node.js was not found in PATH.
    echo Activate Node.js 22 manually, then run this script again.
    goto failed
)

for /f "delims=" %%V in ('node --version 2^>nul') do set "NODE_VERSION=%%V"
if not defined NODE_VERSION (
    echo ERROR: Could not read the Node.js version.
    goto failed
)

echo Using Node.js %NODE_VERSION%.
echo %NODE_VERSION% | findstr /r /c:"^v22\." >nul
if errorlevel 1 (
    echo ERROR: Angular requires Node.js 22.
    echo Activate Node.js 22 manually, then run this script again.
    goto failed
)

cd /d "%UI_DIR%"
if errorlevel 1 (
    echo ERROR: Could not enter "%UI_DIR%".
    goto failed
)

if not exist "node_modules" (
    echo Installing frontend dependencies...
    call npm.cmd ci
    if errorlevel 1 (
        echo ERROR: Dependency installation failed.
        goto failed
    )
)

if not exist "android\app\build.gradle" (
    echo Creating the Android project for the first time...
    call npm.cmd run cap:add:android
    if errorlevel 1 (
        echo ERROR: Capacitor could not create the Android project.
        goto failed
    )
)

echo Building the mobile app and syncing Android files...
call npm.cmd run cap:sync:android:lan
if errorlevel 1 (
    echo ERROR: Mobile build or Capacitor sync failed.
    goto failed
)

echo Opening Android Studio...
call npm.cmd run cap:open:android
if errorlevel 1 (
    echo ERROR: Could not open Android Studio automatically.
    echo Open this project manually: "%UI_DIR%\android"
    goto failed
)

echo.
echo ==========================================
echo Build and sync completed.
echo In Android Studio, select SM-A376E and press Run.
echo ==========================================
pause
exit /b 0

:failed
echo.
echo The Android preparation did not complete.
pause
exit /b 1
