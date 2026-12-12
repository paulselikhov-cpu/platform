@echo off
chcp 65001 >nul
setlocal

for %%I in ("%~dp0..") do set "PROJECT_ROOT=%%~fI"
set "APP_DIR=%PROJECT_ROOT%\babich-frontend"
set "BUILD_MODE=development"
set "EXPO_ANDROID_ARGS=--device"
if /i "%~1"=="release" (
    set "BUILD_MODE=preview"
    set "EXPO_ANDROID_ARGS=--variant preview --device --no-bundler --app-id ru.company.babichchat.preview"
)

echo ==========================================
echo BabichChat Expo Android: build and install ^(%BUILD_MODE%^)
echo ==========================================
echo.

if not exist "%APP_DIR%\package.json" (
    echo ERROR: babich-frontend was not found at "%APP_DIR%".
    goto failed
)

echo Detecting the active IPv4 address on 192.168.0.x...
for /f "delims=" %%I in ('powershell.exe -NoProfile -Command "$ip = Get-NetIPConfiguration | Where-Object { $_.IPv4DefaultGateway } | ForEach-Object { $_.IPv4Address } | Where-Object { $octets = $_.IPAddress.Split([char]46); $octets[0] -eq 192 -and $octets[1] -eq 168 -and $octets[2] -eq 0 } | Select-Object -First 1 -ExpandProperty IPAddress; if ($ip) { $ip }"') do set "BABICH_HOST_IPV4=%%I"
if not defined BABICH_HOST_IPV4 (
    echo ERROR: Could not find an active IPv4 address on 192.168.0.x.
    echo Connect this computer to the local network and try again.
    goto failed
)
set "EXPO_PUBLIC_API_URL=http://%BABICH_HOST_IPV4%"
set "EXPO_PUBLIC_WS_URL=ws://%BABICH_HOST_IPV4%/ws"
rem Pass the detected addresses to Gradle so preview bundle caching tracks host changes.
set "ORG_GRADLE_PROJECT_EXPO_PUBLIC_API_URL=%EXPO_PUBLIC_API_URL%"
set "ORG_GRADLE_PROJECT_EXPO_PUBLIC_WS_URL=%EXPO_PUBLIC_WS_URL%"
echo Backend REST: %EXPO_PUBLIC_API_URL%
echo Backend WebSocket: %EXPO_PUBLIC_WS_URL%
echo.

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
    echo ERROR: This workspace is configured for Node.js 22.
    echo Activate Node.js 22 manually, then run this script again.
    goto failed
)

if not defined ANDROID_HOME set "ANDROID_HOME=%ANDROID_SDK_ROOT%"
if not exist "%ANDROID_HOME%\platform-tools\adb.exe" set "ANDROID_HOME="
if not defined ANDROID_HOME if defined ANDROID_SDK_ROOT if exist "%ANDROID_SDK_ROOT%\platform-tools\adb.exe" set "ANDROID_HOME=%ANDROID_SDK_ROOT%"
if not defined ANDROID_HOME if defined LOCALAPPDATA if exist "%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" set "ANDROID_HOME=%LOCALAPPDATA%\Android\Sdk"
if not defined ANDROID_HOME (
    echo ERROR: Android SDK was not found.
    echo Set ANDROID_HOME or ANDROID_SDK_ROOT, or install it under %%LOCALAPPDATA%%\Android\Sdk.
    goto failed
)
set "ANDROID_SDK_ROOT=%ANDROID_HOME%"
set "ADB=%ANDROID_HOME%\platform-tools\adb.exe"
set "PATH=%ANDROID_HOME%\platform-tools;%ANDROID_HOME%\emulator;%PATH%"
echo Using Android SDK at %ANDROID_HOME%.

cd /d "%APP_DIR%"
if errorlevel 1 (
    echo ERROR: Could not enter "%APP_DIR%".
    goto failed
)

if not exist "node_modules" (
    echo Installing Expo dependencies...
    call npm.cmd ci
    if errorlevel 1 (
        echo ERROR: Dependency installation failed.
        goto failed
    )
)

echo Android devices currently visible to ADB:
"%ADB%" devices -l
if errorlevel 1 (
    echo ERROR: ADB could not list Android devices.
    goto failed
)

echo Select the device or emulator for this %BUILD_MODE% build.
if /i "%BUILD_MODE%"=="preview" if exist "android\app\build.gradle" (
    node plugins\withAndroidPreview.js
    if errorlevel 1 (
        echo ERROR: Could not configure the Android preview build type.
        goto failed
    )
)
if /i "%BUILD_MODE%"=="preview" goto run_android

for /f "delims=" %%P in ('powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0ensure-expo-port.ps1" -Port 8081') do set "EXPO_PORT=%%P"
if not defined EXPO_PORT (
    echo ERROR: Could not prepare an available Expo Metro port.
    goto failed
)
set "EXPO_PORT_ARGS=--port %EXPO_PORT%"

:run_android
call npm.cmd run android -- %EXPO_ANDROID_ARGS% %EXPO_PORT_ARGS%
if errorlevel 1 (
    echo ERROR: Expo Android build or installation failed.
    echo Android devices currently visible to ADB:
    "%ADB%" devices -l
    echo If the selected device disappeared, reconnect it or reopen the emulator before retrying.
    goto failed
)

echo.
echo ==========================================
echo Android %BUILD_MODE% build completed.
echo ==========================================
pause
exit /b 0

:failed
echo.
echo Android preparation did not complete.
pause
exit /b 1
