@echo off
chcp 65001 >nul
setlocal

echo ==========================================
echo Connect Android device over Wi-Fi with ADB
echo ==========================================
echo.

if not defined ANDROID_HOME set "ANDROID_HOME=%ANDROID_SDK_ROOT%"
if not exist "%ANDROID_HOME%\platform-tools\adb.exe" set "ANDROID_HOME="
if not defined ANDROID_HOME if defined ANDROID_SDK_ROOT if exist "%ANDROID_SDK_ROOT%\platform-tools\adb.exe" set "ANDROID_HOME=%ANDROID_SDK_ROOT%"
if not defined ANDROID_HOME if defined LOCALAPPDATA if exist "%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" set "ANDROID_HOME=%LOCALAPPDATA%\Android\Sdk"
if not defined ANDROID_HOME (
    echo ERROR: Android SDK was not found.
    echo Set ANDROID_HOME or ANDROID_SDK_ROOT, or install it under %%LOCALAPPDATA%%\Android\Sdk.
    goto failed
)

set "ADB=%ANDROID_HOME%\platform-tools\adb.exe"
echo Using ADB at "%ADB%".
echo Find the phone IP and pairing port in Android Wireless debugging.
echo.

set /p "PHONE_IP=Phone IP address: "
set /p "PAIRING_PORT=Pairing port: "
powershell.exe -NoProfile -Command "$ipOk = $env:PHONE_IP -match '^\d{1,3}(\.\d{1,3}){3}$' -and @($env:PHONE_IP.Split('.') | Where-Object { [int]$_ -gt 255 }).Count -eq 0; $port = 0; $portOk = $env:PAIRING_PORT -match '^\d{1,5}$' -and [int]::TryParse($env:PAIRING_PORT, [ref]$port) -and $port -ge 1 -and $port -le 65535; if (-not $ipOk -or -not $portOk) { exit 1 }"
if errorlevel 1 (
    echo ERROR: Enter a valid IPv4 address and pairing port.
    goto failed
)

echo.
echo Enter the pairing code shown on the phone when ADB asks for it.
"%ADB%" pair "%PHONE_IP%:%PAIRING_PORT%"
if errorlevel 1 (
    echo ERROR: ADB pairing failed.
    goto failed
)

echo.
echo Now get the connection port from the main Wireless debugging screen.
echo It may differ from the pairing port.
set /p "CONNECT_PORT=Connection port: "
powershell.exe -NoProfile -Command "$port = 0; $portOk = $env:CONNECT_PORT -match '^\d{1,5}$' -and [int]::TryParse($env:CONNECT_PORT, [ref]$port) -and $port -ge 1 -and $port -le 65535; if (-not $portOk) { exit 1 }"
if errorlevel 1 (
    echo ERROR: Enter a valid connection port.
    goto failed
)

echo.
"%ADB%" connect "%PHONE_IP%:%CONNECT_PORT%"
if errorlevel 1 (
    echo ERROR: ADB could not connect to the phone.
    goto failed
)

echo.
echo ADB devices:
"%ADB%" devices -l
if errorlevel 1 (
    echo ERROR: ADB could not list devices.
    goto failed
)

echo.
echo If the phone is listed with status "device", rerun the Expo Android launcher.
pause
exit /b 0

:failed
echo.
pause
exit /b 1
