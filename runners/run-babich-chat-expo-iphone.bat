@echo off
chcp 65001 >nul
setlocal

for %%I in ("%~dp0..") do set "PROJECT_ROOT=%%~fI"
set "APP_DIR=%PROJECT_ROOT%\babich-frontend"
set "BUILD_IOS=1"
if /i "%~1"=="start" set "BUILD_IOS=0"
if not "%~1"=="" if /i not "%~1"=="start" goto usage

echo ==========================================
echo BabichChat Expo iPhone development client
echo ==========================================
echo.

if not exist "%APP_DIR%\package.json" (
    echo ERROR: babich-frontend was not found at "%APP_DIR%".
    goto failed
)
if not exist "%APP_DIR%\eas.json" (
    echo ERROR: eas.json was not found at "%APP_DIR%".
    goto failed
)

echo Detecting the active IPv4 address on 192.168.0.x...
for /f "delims=" %%I in ('powershell.exe -NoProfile -Command "$ip = Get-NetIPConfiguration | Where-Object { $_.IPv4DefaultGateway } | ForEach-Object { $_.IPv4Address } | Where-Object { $octets = $_.IPAddress.Split([char]46); $octets[0] -eq 192 -and $octets[1] -eq 168 -and $octets[2] -eq 0 } | Select-Object -First 1 -ExpandProperty IPAddress; if ($ip) { $ip }"') do set "BABICH_HOST_IPV4=%%I"
if not defined BABICH_HOST_IPV4 (
    echo ERROR: Could not find an active IPv4 address on 192.168.0.x.
    echo Connect this computer to the local network and try again.
    goto failed
)
set "EXPO_PUBLIC_API_URL=http://%BABICH_HOST_IPV4%:8080"
set "EXPO_PUBLIC_WS_URL=ws://%BABICH_HOST_IPV4%:8080/ws"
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

if "%BUILD_IOS%"=="1" (
    echo.
    echo Building the iOS development client with EAS.
    echo The first build may ask you to sign in, link an EAS project, and configure iOS credentials.
    call npx.cmd eas-cli@latest build --profile development --platform ios
    if errorlevel 1 (
        echo ERROR: The iOS EAS development build failed.
        goto failed
    )
    echo.
    echo Install the iOS development build on your iPhone using the EAS build link above.
    pause
)

echo.
echo Starting Metro for the iOS development client.
echo Open the QR code with the installed BabichChat development build, not Expo Go.
for /f "delims=" %%P in ('powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0ensure-expo-port.ps1" -Port 8081') do set "EXPO_PORT=%%P"
if not defined EXPO_PORT (
    echo ERROR: Could not prepare an available Expo Metro port.
    goto failed
)
call npm.cmd run start -- --dev-client --port %EXPO_PORT%
if errorlevel 1 (
    echo ERROR: Expo development server failed to start.
    goto failed
)

exit /b 0

:usage
echo Usage: %~nx0 [start]
echo   No argument  Build the iOS development client with EAS, then start Metro.
echo   start        Skip the cloud build and start Metro for an installed client.
exit /b 2

:failed
echo.
echo iPhone development setup did not complete.
pause
exit /b 1
